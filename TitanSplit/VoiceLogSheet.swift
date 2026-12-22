import AppIntents
import SwiftUI

struct VoiceLogSheet: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let day: DayOfWeek

    @State private var inputText = ""
    @State private var isParsing = false
    @State private var parsedResult: ParsedVoiceSet?
    @State private var selectedExercise: ExercisePlan?
    @State private var errorMessage: String?

    private var exercises: [ExercisePlan] {
        store.plan(for: day).exercises
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Siri Shortcut Tip Card
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "waveform.and.mic")
                                .font(.title3)
                                .foregroundStyle(.orange)
                            Text("Hands-Free with Siri & Apple Intelligence")
                                .font(.subheadline.bold())
                        }

                        Text("Say \"Hey Siri, tell TitanSplit my set\" or \"Hey Siri, log a set in TitanSplit\", then say \"80 for 6\". Siri will confirm your active lift (like Deadlift), lock the set, and start your rest timer & Live Activity.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 6) {
                            Image(systemName: VoiceSetParser.isAppleFoundationModelsAvailable ? "sparkles" : "cpu")
                                .font(.caption2)
                            Text(
                                VoiceSetParser.isAppleFoundationModelsAvailable
                                    ? "Apple Foundation Models (On-Device AI) Ready"
                                    : "Smart Offline Parser Active (AFM auto-enables on supported devices)"
                            )
                            .font(.caption2.bold())
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            (VoiceSetParser.isAppleFoundationModelsAvailable ? Color.purple : Color.orange).opacity(0.14),
                            in: Capsule()
                        )
                        .foregroundStyle(VoiceSetParser.isAppleFoundationModelsAvailable ? .purple : .orange)
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    // Quick In-App Dictation / AI Parser Box
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Quick Voice / AI Log")
                            .font(.headline)

                        TextField("Dictate or type: \"80 for 6\" or \"140 for 3 deadlift\"", text: $inputText)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .submitLabel(.go)
                            .onSubmit {
                                Task { await runParse() }
                            }

                        Button {
                            Task { await runParse() }
                        } label: {
                            HStack {
                                if isParsing {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "sparkles")
                                }
                                Text(isParsing ? "Understanding with AI..." : "Parse Set")
                                    .font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? Color.secondary.opacity(0.35)
                                    : Color.orange,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .foregroundStyle(.white)
                        }
                        .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isParsing)
                        .buttonStyle(.plain)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    // Clarification & Lock Confirmation Card
                    if let parsed = parsedResult, let target = selectedExercise {
                        let nextSetNum = (store.sets(for: day, exercise: target).firstIndex(where: { !$0.isCompleted })
                            ?? store.sets(for: day, exercise: target).count) + 1

                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Confirm & Lock Set", systemImage: "checkmark.shield.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.orange)
                                Spacer()
                                if parsed.usedAppleFoundationModels {
                                    Label("AFM", systemImage: "sparkles")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.purple)
                                }
                            }

                            Text("Did you mean \(target.name) — Set \(nextSetNum) at \(parsed.weight.cleanWeight) \(store.unit.label) × \(parsed.reps) reps?")
                                .font(.subheadline.weight(.medium))

                            if exercises.count > 1 {
                                Picker("Exercise", selection: Binding(
                                    get: { target.id },
                                    set: { newID in
                                        if let match = exercises.first(where: { $0.id == newID }) {
                                            selectedExercise = match
                                        }
                                    }
                                )) {
                                    ForEach(exercises) { ex in
                                        Text(ex.name).tag(ex.id)
                                    }
                                }
                                .pickerStyle(.menu)
                            }

                            Button {
                                store.logSetFromVoice(
                                    weight: parsed.weight,
                                    reps: parsed.reps,
                                    exercise: target,
                                    on: day
                                )
                                dismiss()
                            } label: {
                                Label("Yes, Lock Set & Start Rest Timer", systemImage: "lock.fill")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.green, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
                        )
                    }
                }
                .padding(16)
            }
            .navigationTitle("Siri & AI Voice Log")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func runParse() async {
        errorMessage = nil
        isParsing = true
        defer { isParsing = false }

        guard !exercises.isEmpty else {
            errorMessage = "No exercises scheduled for this day."
            return
        }

        guard let parsed = await VoiceSetParser.parse(
            utterance: inputText,
            todaysExercises: exercises.map(\.name),
            unit: store.unit
        ) else {
            errorMessage = "Couldn't find weight & reps. Try \"80 for 6\" or \"140 for 3 deadlift\"."
            parsedResult = nil
            return
        }

        parsedResult = parsed
        if let mentioned = parsed.exerciseName,
           let matched = store.matchExercise(named: mentioned, on: day) {
            selectedExercise = matched
        } else {
            selectedExercise = store.activeExercise(for: day)?.exercise ?? exercises.first
        }
    }
}
