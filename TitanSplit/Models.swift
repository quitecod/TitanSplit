import Foundation
import Observation
import SwiftUI

enum DayOfWeek: Int, CaseIterable, Codable, Identifiable, Sendable {
    case mon = 1
    case tue = 2
    case wed = 3
    case thu = 4
    case fri = 5
    case sat = 6
    case sun = 7

    var id: Int { rawValue }

    var shortName: String {
        switch self {
        case .mon: "Mon"
        case .tue: "Tue"
        case .wed: "Wed"
        case .thu: "Thu"
        case .fri: "Fri"
        case .sat: "Sat"
        case .sun: "Sun"
        }
    }

    var fullName: String {
        switch self {
        case .mon: "Monday"
        case .tue: "Tuesday"
        case .wed: "Wednesday"
        case .thu: "Thursday"
        case .fri: "Friday"
        case .sat: "Saturday"
        case .sun: "Sunday"
        }
    }

    static var today: DayOfWeek {
        // Calendar weekday: Sun=1, Mon=2, ..., Sat=7
        let weekday = Calendar.current.component(.weekday, from: Date())
        switch weekday {
        case 1: return .sun
        case 2: return .mon
        case 3: return .tue
        case 4: return .wed
        case 5: return .thu
        case 6: return .fri
        case 7: return .sat
        default: return .mon
        }
    }
}

struct SetDraft: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var weightKg: Double
    var reps: Int
    var isCompleted: Bool = false
    var isWarmup: Bool = false

    var volumeKg: Double {
        isCompleted ? weightKg * Double(reps) : 0
    }
}

struct ExercisePlan: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var name: String
    var muscleTag: String
    var prescribedSets: [SetDraft]
    var notes: String = ""
    var prTargetKg: Double?
    var defaultRestSeconds: Int = 90
}

struct WorkoutDayPlan: Identifiable, Codable, Hashable, Sendable {
    var id: DayOfWeek { day }
    var day: DayOfWeek
    var muscleGroup: String
    var subtitle: String
    var systemImage: String
    var accentHex: String
    var isRestDay: Bool = false
    var exercises: [ExercisePlan]

    var totalPrescribedSets: Int {
        exercises.reduce(0) { $0 + $1.prescribedSets.count }
    }
}

struct CompletedExerciseLog: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var exerciseName: String
    var sets: [SetDraft]
    var notes: String = ""

    var topWeightKg: Double {
        sets.filter(\.isCompleted).map(\.weightKg).max() ?? 0
    }

    var totalVolumeKg: Double {
        sets.reduce(0) { $0 + $1.volumeKg }
    }

    var bestEstimated1RM: Double {
        // Epley formula: w * (1 + r / 30)
        sets.filter { $0.isCompleted && $0.reps > 0 }
            .map { set in
                if set.reps == 1 { return set.weightKg }
                return set.weightKg * (1.0 + Double(set.reps) / 30.0)
            }
            .max() ?? 0
    }
}

struct WorkoutSessionLog: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var date: Date
    var day: DayOfWeek
    var muscleGroup: String
    var exercises: [CompletedExerciseLog]
    var durationMinutes: Int
    var sessionNotes: String = ""

    var totalVolumeKg: Double {
        exercises.reduce(0) { $0 + $1.totalVolumeKg }
    }

    var completedSetCount: Int {
        exercises.reduce(0) { sum, ex in
            sum + ex.sets.filter(\.isCompleted).count
        }
    }
}

struct PersonalRecord: Identifiable, Codable, Hashable, Sendable {
    var id: String { exerciseName }
    var exerciseName: String
    var weightKg: Double
    var reps: Int
    var date: Date
    var estimated1RM: Double
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 1.0
            g = 0.42
            b = 0.17
        }
        self.init(red: r, green: g, blue: b)
    }
}

@MainActor
@Observable
final class WorkoutStore {
    var plans: [WorkoutDayPlan] = DefaultSplit.plans
    var selectedDay: DayOfWeek = .today
    var activeDrafts: [DayOfWeek: [UUID: [SetDraft]]] = [:]
    var activeNotes: [DayOfWeek: String] = [:]
    var restDayChecklist: Set<String> = []
    var sessions: [WorkoutSessionLog] = []
    var records: [PersonalRecord] = []
    var syncStatus: String = "Local"
    var isSyncing: Bool = false

    let api = APIClient()

    // Rest timer state
    var restRemainingSeconds: Int = 0
    var restTotalSeconds: Int = 90
    var isRestTimerRunning: Bool = false
    private var timerTask: Task<Void, Never>?

    private struct PersistedState: Codable {
        var sessions: [WorkoutSessionLog]
        var records: [PersonalRecord]
        var restDayChecklist: [String]
    }

    private var storageURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("titanSplit_data.json")
    }

    init() {
        load()
        resetDraftsIfNeeded()
        Task { [weak self] in
            await self?.syncFromServer()
        }
    }

    func plan(for day: DayOfWeek) -> WorkoutDayPlan {
        plans.first(where: { $0.day == day }) ?? plans[0]
    }

    func sets(for day: DayOfWeek, exercise: ExercisePlan) -> [SetDraft] {
        activeDrafts[day]?[exercise.id] ?? exercise.prescribedSets
    }

    func updateSet(day: DayOfWeek, exercise: ExercisePlan, setIndex: Int, transform: (inout SetDraft) -> Void) {
        var current = sets(for: day, exercise: exercise)
        guard current.indices.contains(setIndex) else { return }
        let wasCompleted = current[setIndex].isCompleted
        transform(&current[setIndex])
        var dayMap = activeDrafts[day] ?? [:]
        dayMap[exercise.id] = current
        activeDrafts[day] = dayMap

        if !wasCompleted && current[setIndex].isCompleted {
            startRestTimer(seconds: exercise.defaultRestSeconds)
        }
    }

    func addSet(day: DayOfWeek, exercise: ExercisePlan) {
        var current = sets(for: day, exercise: exercise)
        let last = current.last ?? SetDraft(weightKg: 20, reps: 10)
        current.append(SetDraft(weightKg: last.weightKg, reps: last.reps, isCompleted: false))
        var dayMap = activeDrafts[day] ?? [:]
        dayMap[exercise.id] = current
        activeDrafts[day] = dayMap
    }

    func removeLastSet(day: DayOfWeek, exercise: ExercisePlan) {
        var current = sets(for: day, exercise: exercise)
        guard current.count > 1 else { return }
        current.removeLast()
        var dayMap = activeDrafts[day] ?? [:]
        dayMap[exercise.id] = current
        activeDrafts[day] = dayMap
    }

    func currentVolume(for day: DayOfWeek) -> Double {
        let dayPlan = plan(for: day)
        return dayPlan.exercises.reduce(0) { sum, ex in
            sum + sets(for: day, exercise: ex).reduce(0) { $0 + $1.volumeKg }
        }
    }

    func completionProgress(for day: DayOfWeek) -> (completed: Int, total: Int) {
        let dayPlan = plan(for: day)
        var completed = 0
        var total = 0
        for ex in dayPlan.exercises {
            let exSets = sets(for: day, exercise: ex)
            total += exSets.count
            completed += exSets.filter(\.isCompleted).count
        }
        return (completed, total)
    }

    @discardableResult
    func saveSession(for day: DayOfWeek) -> (session: WorkoutSessionLog, newPRs: [PersonalRecord]) {
        let dayPlan = plan(for: day)
        let exerciseLogs: [CompletedExerciseLog] = dayPlan.exercises.compactMap { ex in
            let currentSets = sets(for: day, exercise: ex)
            guard currentSets.contains(where: \.isCompleted) else { return nil }
            return CompletedExerciseLog(
                exerciseName: ex.name,
                sets: currentSets,
                notes: ex.notes
            )
        }

        let session = WorkoutSessionLog(
            date: Date(),
            day: day,
            muscleGroup: dayPlan.muscleGroup,
            exercises: exerciseLogs,
            durationMinutes: max(20, exerciseLogs.count * 12),
            sessionNotes: activeNotes[day] ?? ""
        )

        sessions.insert(session, at: 0)

        var newPRs: [PersonalRecord] = []
        for exLog in exerciseLogs {
            guard let bestSet = exLog.sets.filter(\.isCompleted).max(by: { $0.weightKg < $1.weightKg }) else {
                continue
            }
            let e1rm = bestSet.reps > 1
                ? bestSet.weightKg * (1.0 + Double(bestSet.reps) / 30.0)
                : bestSet.weightKg
            let candidate = PersonalRecord(
                exerciseName: exLog.exerciseName,
                weightKg: bestSet.weightKg,
                reps: bestSet.reps,
                date: session.date,
                estimated1RM: e1rm
            )

            if let existingIndex = records.firstIndex(where: { $0.exerciseName == exLog.exerciseName }) {
                if candidate.weightKg > records[existingIndex].weightKg ||
                    (candidate.weightKg == records[existingIndex].weightKg && candidate.reps > records[existingIndex].reps) {
                    records[existingIndex] = candidate
                    newPRs.append(candidate)
                }
            } else {
                records.append(candidate)
                newPRs.append(candidate)
            }
        }

        // Reset drafts for the saved day so next week starts clean
        activeDrafts[day] = nil
        activeNotes[day] = nil
        stopRestTimer()
        save()
        let recordsSnapshot = records
        Task { [weak self] in
            await self?.pushSessionToServer(session, records: recordsSnapshot)
        }
        return (session, newPRs)
    }

    func toggleRestItem(_ item: String) {
        if restDayChecklist.contains(item) {
            restDayChecklist.remove(item)
        } else {
            restDayChecklist.insert(item)
        }
        save()
        let list = Array(restDayChecklist)
        Task { [weak self] in
            try? await self?.api.updateChecklist(list)
        }
    }

    // MARK: - Rest Timer
    func startRestTimer(seconds: Int) {
        timerTask?.cancel()
        restTotalSeconds = seconds
        restRemainingSeconds = seconds
        isRestTimerRunning = true

        timerTask = Task { [weak self] in
            while let self, !Task.isCancelled, self.restRemainingSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                self.restRemainingSeconds -= 1
            }
            if let self, self.restRemainingSeconds == 0 {
                self.isRestTimerRunning = false
            }
        }
    }

    func stopRestTimer() {
        timerTask?.cancel()
        timerTask = nil
        isRestTimerRunning = false
        restRemainingSeconds = 0
    }

    // MARK: - Derived Stats
    var weeklyVolumeKg: Double {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessions.filter { $0.date >= weekAgo }.reduce(0) { $0 + $1.totalVolumeKg }
    }

    var weeklySessionsCount: Int {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessions.filter { $0.date >= weekAgo }.count
    }

    var trackedLiftNames: [String] {
        ["Deadlift", "Squats", "Flat Bench Press", "Barbell Row"]
    }

    func historyPoints(for exerciseName: String) -> [(date: Date, topWeight: Double, e1rm: Double)] {
        sessions
            .reversed()
            .compactMap { session in
                guard let ex = session.exercises.first(where: { $0.exerciseName == exerciseName }),
                      ex.topWeightKg > 0 else { return nil }
                return (date: session.date, topWeight: ex.topWeightKg, e1rm: ex.bestEstimated1RM)
            }
    }

    var weeklyVolumeHistory: [(weekStart: Date, volumeKg: Double)] {
        let cal = Calendar.current
        var buckets: [Date: Double] = [:]
        for session in sessions {
            let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: session.date)
            if let weekStart = cal.date(from: comps) {
                buckets[weekStart, default: 0] += session.totalVolumeKg
            }
        }
        return buckets
            .map { (weekStart: $0.key, volumeKg: $0.value) }
            .sorted { $0.weekStart < $1.weekStart }
            .suffix(6)
            .map { $0 }
    }

    func clearAllHistory() {
        sessions = []
        records = DefaultSplit.baselineRecords
        save()
        Task { [weak self] in
            try? await self?.api.clearSessions()
        }
    }

    // MARK: - Server Sync
    func syncFromServer() async {
        isSyncing = true
        syncStatus = "Syncing…"
        defer { isSyncing = false }
        do {
            let remote = try await api.fetchState()
            sessions = remote.sessions
            if !remote.records.isEmpty {
                records = remote.records
            }
            restDayChecklist = Set(remote.restDayChecklist)
            save()
            syncStatus = "Synced"
        } catch {
            syncStatus = "Offline"
        }
    }

    private func pushSessionToServer(_ session: WorkoutSessionLog, records: [PersonalRecord]) async {
        syncStatus = "Syncing…"
        do {
            try await api.saveSession(session, records: records)
            syncStatus = "Synced"
        } catch {
            syncStatus = "Saved Locally"
        }
    }

    // MARK: - Persistence
    private func resetDraftsIfNeeded() {
        for plan in plans where !plan.isRestDay {
            if activeDrafts[plan.day] == nil {
                var map: [UUID: [SetDraft]] = [:]
                for ex in plan.exercises {
                    map[ex.id] = ex.prescribedSets
                }
                activeDrafts[plan.day] = map
            }
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            records = DefaultSplit.baselineRecords
            return
        }
        sessions = state.sessions
        records = state.records
        restDayChecklist = Set(state.restDayChecklist)
    }

    private func save() {
        let state = PersistedState(
            sessions: sessions,
            records: records,
            restDayChecklist: Array(restDayChecklist)
        )
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }
}

enum DefaultSplit {
    static let plans: [WorkoutDayPlan] = [
        WorkoutDayPlan(
            day: .mon,
            muscleGroup: "Legs",
            subtitle: "Quad & Hamstring Strength",
            systemImage: "figure.strengthtraining.traditional",
            accentHex: "#FF6B2C",
            exercises: [
                ExercisePlan(
                    name: "Squats",
                    muscleTag: "Quads / Glutes",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 10),
                        SetDraft(weightKg: 60, reps: 8),
                        SetDraft(weightKg: 80, reps: 6)
                    ],
                    notes: "Occasional 100 kg PR (3–4 reps)",
                    prTargetKg: 100,
                    defaultRestSeconds: 150
                ),
                ExercisePlan(
                    name: "Front Leg Curls",
                    muscleTag: "Quads",
                    prescribedSets: [
                        SetDraft(weightKg: 60, reps: 12),
                        SetDraft(weightKg: 70, reps: 10),
                        SetDraft(weightKg: 80, reps: 8)
                    ],
                    defaultRestSeconds: 90
                ),
                ExercisePlan(
                    name: "Reverse Leg Curls",
                    muscleTag: "Hamstrings",
                    prescribedSets: [
                        SetDraft(weightKg: 50, reps: 12),
                        SetDraft(weightKg: 60, reps: 10),
                        SetDraft(weightKg: 70, reps: 8)
                    ],
                    defaultRestSeconds: 90
                ),
                ExercisePlan(
                    name: "Calf Raises",
                    muscleTag: "Calves",
                    prescribedSets: [
                        SetDraft(weightKg: 30, reps: 15),
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 50, reps: 12)
                    ],
                    defaultRestSeconds: 60
                )
            ]
        ),
        WorkoutDayPlan(
            day: .tue,
            muscleGroup: "Back",
            subtitle: "Width & Mid-Back Thickness",
            systemImage: "figure.rower",
            accentHex: "#3B82F6",
            exercises: [
                ExercisePlan(
                    name: "Lat Pulldown",
                    muscleTag: "Lats",
                    prescribedSets: [
                        SetDraft(weightKg: 60, reps: 12),
                        SetDraft(weightKg: 70, reps: 10),
                        SetDraft(weightKg: 80, reps: 8)
                    ],
                    defaultRestSeconds: 90
                ),
                ExercisePlan(
                    name: "Seated Row",
                    muscleTag: "Mid Back",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 50, reps: 10),
                        SetDraft(weightKg: 60, reps: 10)
                    ],
                    defaultRestSeconds: 90
                ),
                ExercisePlan(
                    name: "Barbell Row",
                    muscleTag: "Upper / Lower Back",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 10),
                        SetDraft(weightKg: 60, reps: 8),
                        SetDraft(weightKg: 80, reps: 6)
                    ],
                    prTargetKg: 80,
                    defaultRestSeconds: 120
                )
            ]
        ),
        WorkoutDayPlan(
            day: .wed,
            muscleGroup: "Chest",
            subtitle: "Pressing Power & Fly Isolation",
            systemImage: "dumbbell.fill",
            accentHex: "#EF4444",
            exercises: [
                ExercisePlan(
                    name: "Flat Bench Press",
                    muscleTag: "Mid Chest",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 10),
                        SetDraft(weightKg: 60, reps: 8),
                        SetDraft(weightKg: 80, reps: 5)
                    ],
                    prTargetKg: 80,
                    defaultRestSeconds: 150
                ),
                ExercisePlan(
                    name: "Incline Dumbbell Press",
                    muscleTag: "Upper Chest",
                    prescribedSets: [
                        SetDraft(weightKg: 20, reps: 10),
                        SetDraft(weightKg: 22.5, reps: 8),
                        SetDraft(weightKg: 25, reps: 8)
                    ],
                    defaultRestSeconds: 120
                ),
                ExercisePlan(
                    name: "Chest Fly",
                    muscleTag: "Inner / Outer Chest",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 50, reps: 10),
                        SetDraft(weightKg: 60, reps: 10)
                    ],
                    defaultRestSeconds: 90
                )
            ]
        ),
        WorkoutDayPlan(
            day: .thu,
            muscleGroup: "Arms",
            subtitle: "Biceps, Forearms & Grip",
            systemImage: "hand.raised.fill",
            accentHex: "#8B5CF6",
            exercises: [
                ExercisePlan(
                    name: "Dumbbell Curl",
                    muscleTag: "Biceps",
                    prescribedSets: [
                        SetDraft(weightKg: 15, reps: 12),
                        SetDraft(weightKg: 18, reps: 10),
                        SetDraft(weightKg: 20, reps: 8)
                    ],
                    defaultRestSeconds: 75
                ),
                ExercisePlan(
                    name: "Hammer Curl",
                    muscleTag: "Brachialis",
                    prescribedSets: [
                        SetDraft(weightKg: 20, reps: 10),
                        SetDraft(weightKg: 23, reps: 8),
                        SetDraft(weightKg: 25, reps: 6)
                    ],
                    defaultRestSeconds: 75
                ),
                ExercisePlan(
                    name: "Reverse Grip Biceps Curl",
                    muscleTag: "Brachioradialis",
                    prescribedSets: [
                        SetDraft(weightKg: 10, reps: 12),
                        SetDraft(weightKg: 20, reps: 10),
                        SetDraft(weightKg: 25, reps: 8)
                    ],
                    defaultRestSeconds: 75
                ),
                ExercisePlan(
                    name: "Forearms",
                    muscleTag: "Wrist Flexors",
                    prescribedSets: [
                        SetDraft(weightKg: 30, reps: 15),
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 50, reps: 10)
                    ],
                    defaultRestSeconds: 60
                ),
                ExercisePlan(
                    name: "Finger Extensors",
                    muscleTag: "Grip Balance",
                    prescribedSets: [
                        SetDraft(weightKg: 10, reps: 15)
                    ],
                    notes: "Single set to balance forearm extensors",
                    defaultRestSeconds: 45
                )
            ]
        ),
        WorkoutDayPlan(
            day: .fri,
            muscleGroup: "Shoulders & Tris",
            subtitle: "Delts, Traps & Triceps",
            systemImage: "figure.arms.open",
            accentHex: "#F59E0B",
            exercises: [
                ExercisePlan(
                    name: "Dumbbell Shoulder Press",
                    muscleTag: "Front / Side Delts",
                    prescribedSets: [
                        SetDraft(weightKg: 18, reps: 10),
                        SetDraft(weightKg: 20, reps: 8),
                        SetDraft(weightKg: 22.5, reps: 8)
                    ],
                    defaultRestSeconds: 120
                ),
                ExercisePlan(
                    name: "Lateral Raises",
                    muscleTag: "Side Delts",
                    prescribedSets: [
                        SetDraft(weightKg: 8, reps: 15),
                        SetDraft(weightKg: 10, reps: 12),
                        SetDraft(weightKg: 12.5, reps: 10)
                    ],
                    defaultRestSeconds: 60
                ),
                ExercisePlan(
                    name: "Face Pullover",
                    muscleTag: "Rear Delts / Posture",
                    prescribedSets: [
                        SetDraft(weightKg: 30, reps: 15),
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 50, reps: 12)
                    ],
                    defaultRestSeconds: 60
                ),
                ExercisePlan(
                    name: "Barbell Shrugs",
                    muscleTag: "Traps",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 60, reps: 10),
                        SetDraft(weightKg: 80, reps: 8)
                    ],
                    defaultRestSeconds: 90
                ),
                ExercisePlan(
                    name: "Triceps Pushdown",
                    muscleTag: "Triceps",
                    prescribedSets: [
                        SetDraft(weightKg: 40, reps: 12),
                        SetDraft(weightKg: 50, reps: 10),
                        SetDraft(weightKg: 60, reps: 8)
                    ],
                    defaultRestSeconds: 75
                )
            ]
        ),
        WorkoutDayPlan(
            day: .sat,
            muscleGroup: "Rest / Recovery",
            subtitle: "Recharge Before Deadlift Sunday",
            systemImage: "moon.stars.fill",
            accentHex: "#10B981",
            isRestDay: true,
            exercises: []
        ),
        WorkoutDayPlan(
            day: .sun,
            muscleGroup: "Posterior Chain",
            subtitle: "Deadlift Progression Ladder",
            systemImage: "flame.fill",
            accentHex: "#EC4899",
            exercises: [
                ExercisePlan(
                    name: "Deadlift",
                    muscleTag: "Posterior Chain",
                    prescribedSets: [
                        SetDraft(weightKg: 60, reps: 8, isWarmup: true),
                        SetDraft(weightKg: 80, reps: 6, isWarmup: true),
                        SetDraft(weightKg: 100, reps: 5, isWarmup: true),
                        SetDraft(weightKg: 120, reps: 4),
                        SetDraft(weightKg: 140, reps: 3),
                        SetDraft(weightKg: 160, reps: 2),
                        SetDraft(weightKg: 180, reps: 1)
                    ],
                    notes: "Start with 60 kg; ramp 80 → 100 → 120 → 140 → 160 → 180 kg",
                    prTargetKg: 180,
                    defaultRestSeconds: 180
                )
            ]
        )
    ]

    static let baselineRecords: [PersonalRecord] = [
        PersonalRecord(exerciseName: "Deadlift", weightKg: 180, reps: 1, date: Date(), estimated1RM: 180),
        PersonalRecord(exerciseName: "Squats", weightKg: 100, reps: 3, date: Date(), estimated1RM: 110),
        PersonalRecord(exerciseName: "Flat Bench Press", weightKg: 80, reps: 5, date: Date(), estimated1RM: 93.3),
        PersonalRecord(exerciseName: "Barbell Row", weightKg: 80, reps: 6, date: Date(), estimated1RM: 96)
    ]

    static let recoveryChecklist: [String] = [
        "10,000+ easy steps or light walk",
        "10 min hip flexor & hamstring mobility",
        "High-protein meals (eggs, paneer/curd, dal, rice)",
        "3–4 L water & electrolytes",
        "7.5–8 hours sleep before Deadlift Sunday"
    ]

}

extension Double {
    var cleanWeight: String {
        truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", self)
            : String(format: "%.1f", self)
    }
}
