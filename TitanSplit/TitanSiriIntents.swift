import AppIntents
import SwiftUI

// MARK: - Exercise App Entity (for Siri & Shortcuts)

nonisolated struct ExerciseAppEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Exercise"
    static var defaultQuery = ExerciseEntityQuery()

    var id: String
    var name: String
    var muscleTag: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(muscleTag)")
    }
}

nonisolated struct ExerciseEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ExerciseAppEntity] {
        await MainActor.run {
            let store = WorkoutStore.shared
            let allExercises = store.plans.flatMap(\.exercises)
            return identifiers.compactMap { id in
                guard let ex = allExercises.first(where: { $0.id.uuidString == id }) else { return nil }
                return ExerciseAppEntity(id: ex.id.uuidString, name: ex.name, muscleTag: ex.muscleTag)
            }
        }
    }

    func suggestedEntities() async throws -> [ExerciseAppEntity] {
        await MainActor.run {
            let store = WorkoutStore.shared
            let todayPlan = store.plan(for: .today)
            let source = todayPlan.exercises.isEmpty ? store.plans.flatMap(\.exercises) : todayPlan.exercises
            return source.map { ExerciseAppEntity(id: $0.id.uuidString, name: $0.name, muscleTag: $0.muscleTag) }
        }
    }
}

// MARK: - Primary Voice / Apple Foundation Models Intent

nonisolated struct LogVoiceSetIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Set by Voice"
    static var description = IntentDescription(
        "Say something like '80 for 6'. Uses on-device Apple Foundation Models to parse weight & reps, confirms the exercise with Siri, locks the set, and starts your rest timer & Live Activity."
    )
    static var openAppWhenRun: Bool = false

    @Parameter(
        title: "Set Details",
        description: "Weight and reps, e.g. '80 for 6' or '140 for 3 deadlift'",
        requestValueDialog: IntentDialog("What did you lift? Say weight and reps, like 80 for 6.")
    )
    var spokenText: String

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let context = await MainActor.run { () -> (exercises: [ExercisePlan], unit: WeightUnit, day: DayOfWeek) in
            let store = WorkoutStore.shared
            let today = DayOfWeek.today
            return (store.plan(for: today).exercises, store.unit, today)
        }

        guard !context.exercises.isEmpty else {
            return .result(
                dialog: IntentDialog("Today is a rest day in TitanSplit. Switch to a training day in the app to log sets."),
                view: VoiceSetLoggedSnippet(
                    title: "Rest Day",
                    subtitle: "No exercises scheduled today",
                    platesSummary: "",
                    usedAFM: false
                )
            )
        }

        let exerciseNames = context.exercises.map(\.name)
        guard let parsed = await VoiceSetParser.parse(
            utterance: spokenText,
            todaysExercises: exerciseNames,
            unit: context.unit
        ) else {
            return .result(
                dialog: IntentDialog("I couldn't catch the weight and reps. Try saying something like 80 for 6."),
                view: VoiceSetLoggedSnippet(
                    title: "Couldn't Parse Set",
                    subtitle: "Try: \"80 for 6\" or \"140 for 3 deadlift\"",
                    platesSummary: "",
                    usedAFM: false
                )
            )
        }

        // Resolve target exercise: explicit mention or active next exercise in today's workout
        let resolved: (exercise: ExercisePlan, nextSetNumber: Int, needsClarification: Bool) = await MainActor.run {
            let store = WorkoutStore.shared
            if let mentioned = parsed.exerciseName,
               let matched = store.matchExercise(named: mentioned, on: context.day) {
                let sets = store.sets(for: context.day, exercise: matched)
                let nextIdx = sets.firstIndex(where: { !$0.isCompleted }) ?? sets.count
                return (matched, nextIdx + 1, false)
            }
            if let active = store.activeExercise(for: context.day) {
                return (active.exercise, active.nextSetNumber, true)
            }
            return (context.exercises[0], 1, true)
        }

        // Clarify with Siri before locking when the exercise was inferred (e.g. "Did you mean Deadlift?")
        if resolved.needsClarification {
            let weightText = "\(parsed.weight.cleanWeight) \(context.unit.label)"
            try await requestConfirmation(
                actionName: .log,
                dialog: IntentDialog(
                    "Did you mean \(resolved.exercise.name)? Lock Set \(resolved.nextSetNumber) at \(weightText) for \(parsed.reps) reps?"
                )
            )
        }

        // Lock the set & start Rest Timer + Lock Screen / Dynamic Island Live Activity
        let outcome = await MainActor.run {
            WorkoutStore.shared.logSetFromVoice(
                weight: parsed.weight,
                reps: parsed.reps,
                exercise: resolved.exercise,
                on: context.day
            )
        }

        let weightText = "\(parsed.weight.cleanWeight) \(context.unit.label)"
        let nextNote: String
        if let next = outcome.nextSet {
            let platePart = next.platesSummary.isEmpty ? "" : " (\(next.platesSummary))"
            nextNote = " Rest timer started. Next up: \(next.exerciseName) Set \(next.setNumber) at \(next.weightText)\(platePart)."
        } else {
            nextNote = " All sets done for today!"
        }

        return .result(
            dialog: IntentDialog("Locked in \(weightText) for \(parsed.reps) on \(resolved.exercise.name).\(nextNote)"),
            view: VoiceSetLoggedSnippet(
                title: "\(resolved.exercise.name) • Set \(outcome.setNumber)",
                subtitle: "Locked \(weightText) × \(parsed.reps) reps",
                platesSummary: outcome.nextSet?.platesSummary ?? "",
                usedAFM: parsed.usedAppleFoundationModels
            )
        )
    }
}

// MARK: - Structured Quick Log Intent (Weight + Reps + Optional Exercise)

nonisolated struct LogQuickSetIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick Log Weight & Reps"
    static var description = IntentDescription("Logs weight and reps directly into today's active lift and starts your rest timer.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Weight", requestValueDialog: IntentDialog("What weight did you lift?"))
    var weight: Double

    @Parameter(title: "Reps", requestValueDialog: IntentDialog("How many reps?"))
    var reps: Int

    @Parameter(title: "Exercise")
    var exercise: ExerciseAppEntity?

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let context = await MainActor.run { () -> (target: ExercisePlan?, nextSetNum: Int, needsConfirm: Bool, unit: WeightUnit, day: DayOfWeek) in
            let store = WorkoutStore.shared
            let today = DayOfWeek.today
            if let chosen = exercise,
               let match = store.plan(for: today).exercises.first(where: { $0.id.uuidString == chosen.id }) {
                let sets = store.sets(for: today, exercise: match)
                let nextIdx = sets.firstIndex(where: { !$0.isCompleted }) ?? sets.count
                return (match, nextIdx + 1, false, store.unit, today)
            }
            if let active = store.activeExercise(for: today) {
                return (active.exercise, active.nextSetNumber, true, store.unit, today)
            }
            return (nil, 1, false, store.unit, today)
        }

        guard let target = context.target else {
            return .result(
                dialog: IntentDialog("Today is a rest day in TitanSplit."),
                view: VoiceSetLoggedSnippet(title: "Rest Day", subtitle: "No active lift today", platesSummary: "", usedAFM: false)
            )
        }

        let weightText = "\(weight.cleanWeight) \(context.unit.label)"
        if context.needsConfirm {
            try await requestConfirmation(
                actionName: .log,
                dialog: IntentDialog("Did you mean \(target.name)? Lock Set \(context.nextSetNum) at \(weightText) for \(reps) reps?")
            )
        }

        let outcome = await MainActor.run {
            WorkoutStore.shared.logSetFromVoice(weight: weight, reps: reps, exercise: target, on: context.day)
        }

        return .result(
            dialog: IntentDialog("Locked \(weightText) × \(reps) on \(target.name). Rest timer started."),
            view: VoiceSetLoggedSnippet(
                title: "\(target.name) • Set \(outcome.setNumber)",
                subtitle: "Locked \(weightText) × \(reps) reps",
                platesSummary: outcome.nextSet?.platesSummary ?? "",
                usedAFM: false
            )
        )
    }
}

// MARK: - App Shortcuts Provider (Auto-registered with Siri on Install)

nonisolated struct TitanAppShortcuts: AppShortcutsProvider {
    static var shortcutTileColor: ShortcutTileColor { .orange }

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogVoiceSetIntent(),
            phrases: [
                "Tell \(.applicationName) my set",
                "Log a set in \(.applicationName)",
                "Log set with \(.applicationName)",
                "Record a set in \(.applicationName)"
            ],
            shortTitle: "Log Set by Voice",
            systemImageName: "waveform.and.mic"
        )
        AppShortcut(
            intent: LogQuickSetIntent(),
            phrases: [
                "Quick log in \(.applicationName)"
            ],
            shortTitle: "Quick Log Set",
            systemImageName: "dumbbell.fill"
        )
    }
}

// MARK: - Siri Confirmation & Result Snippet View

struct VoiceSetLoggedSnippet: View {
    let title: String
    let subtitle: String
    let platesSummary: String
    let usedAFM: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("TitanSplit", systemImage: "flame.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
                Spacer()
                if usedAFM {
                    Label("Apple Intelligence", systemImage: "sparkles")
                        .font(.caption2.bold())
                        .foregroundStyle(.purple)
                }
            }

            Text(title)
                .font(.headline)

            Text(subtitle)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)

            if !platesSummary.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "scalemass.fill")
                        .font(.caption2)
                    Text("Next plates: \(platesSummary)")
                        .font(.caption.bold())
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.16), in: Capsule())
                .foregroundStyle(.orange)
            }
        }
        .padding(14)
    }
}
