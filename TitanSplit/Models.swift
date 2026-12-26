import Foundation
import Observation
import SwiftUI

// MARK: - Core Enums

enum WeightUnit: String, CaseIterable, Codable, Identifiable, Sendable {
    case kg
    case lb

    var id: String { rawValue }
    var label: String { rawValue }
    var stepIncrement: Double { self == .kg ? 2.5 : 5.0 }
    var barbellWeight: Double { self == .kg ? 20.0 : 45.0 }

    var availablePlates: [Double] {
        self == .kg ? [20, 15, 10, 5, 2.5, 1.25] : [45, 35, 25, 10, 5, 2.5]
    }
}

enum TrainingGoal: String, CaseIterable, Codable, Identifiable, Sendable {
    case strength
    case hypertrophy
    case recomp
    case general

    var id: String { rawValue }

    var title: String {
        switch self {
        case .strength: "Strength & PRs"
        case .hypertrophy: "Muscle Growth"
        case .recomp: "Fat Loss / Recomp"
        case .general: "General Fitness"
        }
    }

    var subtitle: String {
        switch self {
        case .strength: "Heavy compounds, lower reps, longer rest"
        case .hypertrophy: "8–12 rep range, steady weekly volume"
        case .recomp: "High-density sets, steady progression"
        case .general: "Balanced full-body & sustainable pace"
        }
    }

    var systemImage: String {
        switch self {
        case .strength: "trophy.fill"
        case .hypertrophy: "figure.strengthtraining.traditional"
        case .recomp: "flame.fill"
        case .general: "heart.fill"
        }
    }

    var defaultReps: Int {
        switch self {
        case .strength: 5
        case .hypertrophy: 10
        case .recomp: 12
        case .general: 10
        }
    }

    var defaultRestSeconds: Int {
        switch self {
        case .strength: 150
        case .hypertrophy: 90
        case .recomp: 75
        case .general: 90
        }
    }
}

enum EquipmentProfile: String, CaseIterable, Codable, Identifiable, Sendable {
    case fullGym
    case barbellHome
    case dumbbellsOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fullGym: "Full Commercial Gym"
        case .barbellHome: "Barbell & Rack"
        case .dumbbellsOnly: "Dumbbells Only"
        }
    }

    var systemImage: String {
        switch self {
        case .fullGym: "building.2.fill"
        case .barbellHome: "figure.strengthtraining.traditional"
        case .dumbbellsOnly: "dumbbell.fill"
        }
    }
}

enum ReadinessLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case fresh
    case normal
    case fatigued

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fresh: "Fresh"
        case .normal: "Normal"
        case .fatigued: "Fatigued"
        }
    }

    var modeLabel: String {
        switch self {
        case .fresh: "PR Mode (+1 step)"
        case .normal: "Prescribed"
        case .fatigued: "Back-Off (-10%)"
        }
    }

    var systemImage: String {
        switch self {
        case .fresh: "bolt.fill"
        case .normal: "checkmark.circle.fill"
        case .fatigued: "shield.lefthalf.filled"
        }
    }

    var tint: Color {
        switch self {
        case .fresh: .orange
        case .normal: .blue
        case .fatigued: .green
        }
    }
}

enum SplitTemplateID: String, CaseIterable, Codable, Identifiable, Sendable {
    case fullBody3
    case upperLower4
    case pplUpperLower5
    case ppl6
    case titanStrength6

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fullBody3: "3-Day Full Body"
        case .upperLower4: "4-Day Upper / Lower"
        case .pplUpperLower5: "5-Day PPL + Upper/Lower"
        case .ppl6: "6-Day Push / Pull / Legs"
        case .titanStrength6: "6-Day TitanSplit Strength"
        }
    }

    var daysPerWeek: Int {
        switch self {
        case .fullBody3: 3
        case .upperLower4: 4
        case .pplUpperLower5: 5
        case .ppl6, .titanStrength6: 6
        }
    }

    var tagline: String {
        switch self {
        case .fullBody3: "Hit every major lift 3×/week with plenty of recovery"
        case .upperLower4: "Classic strength & hypertrophy balance (2 Upper, 2 Lower)"
        case .pplUpperLower5: "High-frequency upper & lower mix with 2 rest days"
        case .ppl6: "Push, Pull, Legs repeated twice for maximum volume"
        case .titanStrength6: "Dedicated Legs, Back, Chest, Arms, Shoulders + Sunday Deadlift"
        }
    }
}

enum ExperienceLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case beginner
    case intermediate
    case advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: "Beginner"
        case .intermediate: "Intermediate"
        case .advanced: "Advanced"
        }
    }
}

struct UserProfile: Codable, Hashable, Sendable {
    var name: String = ""
    var email: String = ""
    var age: Int? = nil
    var bodyWeight: Double? = nil
    var heightCm: Double? = nil
    var experienceLevel: ExperienceLevel = .intermediate
    var unit: WeightUnit = .kg
    var progressiveOverloadEnabled: Bool = true
    var goal: TrainingGoal = .strength
    var trainingDaysPerWeek: Int = 6
    var equipment: EquipmentProfile = .fullGym
    var splitTemplate: SplitTemplateID = .titanStrength6
    var focusLifts: [String] = ["Deadlift", "Squats", "Flat Bench Press", "Barbell Row"]
    var hasCompletedOnboarding: Bool = false

    init(
        name: String = "",
        email: String = "",
        age: Int? = nil,
        bodyWeight: Double? = nil,
        heightCm: Double? = nil,
        experienceLevel: ExperienceLevel = .intermediate,
        unit: WeightUnit = .kg,
        progressiveOverloadEnabled: Bool = true,
        goal: TrainingGoal = .strength,
        trainingDaysPerWeek: Int = 6,
        equipment: EquipmentProfile = .fullGym,
        splitTemplate: SplitTemplateID = .titanStrength6,
        focusLifts: [String] = ["Deadlift", "Squats", "Flat Bench Press", "Barbell Row"],
        hasCompletedOnboarding: Bool = false
    ) {
        self.name = name
        self.email = email
        self.age = age
        self.bodyWeight = bodyWeight
        self.heightCm = heightCm
        self.experienceLevel = experienceLevel
        self.unit = unit
        self.progressiveOverloadEnabled = progressiveOverloadEnabled
        self.goal = goal
        self.trainingDaysPerWeek = trainingDaysPerWeek
        self.equipment = equipment
        self.splitTemplate = splitTemplate
        self.focusLifts = focusLifts
        self.hasCompletedOnboarding = hasCompletedOnboarding
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? ""
        email = (try? c.decodeIfPresent(String.self, forKey: .email)) ?? ""
        age = try? c.decodeIfPresent(Int.self, forKey: .age)
        bodyWeight = try? c.decodeIfPresent(Double.self, forKey: .bodyWeight)
        heightCm = try? c.decodeIfPresent(Double.self, forKey: .heightCm)
        experienceLevel = (try? c.decodeIfPresent(ExperienceLevel.self, forKey: .experienceLevel)) ?? .intermediate
        unit = (try? c.decodeIfPresent(WeightUnit.self, forKey: .unit)) ?? .kg
        progressiveOverloadEnabled = (try? c.decodeIfPresent(Bool.self, forKey: .progressiveOverloadEnabled)) ?? true
        goal = (try? c.decodeIfPresent(TrainingGoal.self, forKey: .goal)) ?? .strength
        trainingDaysPerWeek = (try? c.decodeIfPresent(Int.self, forKey: .trainingDaysPerWeek)) ?? 6
        equipment = (try? c.decodeIfPresent(EquipmentProfile.self, forKey: .equipment)) ?? .fullGym
        splitTemplate = (try? c.decodeIfPresent(SplitTemplateID.self, forKey: .splitTemplate)) ?? .titanStrength6
        focusLifts = (try? c.decodeIfPresent([String].self, forKey: .focusLifts)) ?? ["Deadlift", "Squats", "Flat Bench Press", "Barbell Row"]
        hasCompletedOnboarding = (try? c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding)) ?? false
    }
}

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

struct PlateBreakdown: Hashable, Sendable {
    let plateWeight: Double
    let countPerSide: Int
}

struct RampStep: Identifiable, Hashable, Sendable {
    let id = UUID()
    let label: String
    let weight: Double
    let reps: Int
    let isWarmup: Bool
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

// MARK: - Store

@MainActor
@Observable
final class WorkoutStore {
    static let shared = WorkoutStore()

    var profile: UserProfile = UserProfile()
    var plans: [WorkoutDayPlan] = SplitTemplates.plans(for: .titanStrength6, goal: .strength, equipment: .fullGym)
    var selectedDay: DayOfWeek = .today
    var todayReadiness: ReadinessLevel = .normal
    var activeDrafts: [DayOfWeek: [UUID: [SetDraft]]] = [:]
    var activeNotes: [DayOfWeek: String] = [:]
    var restDayChecklist: Set<String> = []
    var sessions: [WorkoutSessionLog] = []
    var records: [PersonalRecord] = []

    // Auth & Cloud Sync state
    var authSession: AuthSession? = nil
    var isGuestMode: Bool = false
    var syncStatus: SyncStatus = .idle
    private var cloudSyncTask: Task<Void, Never>?

    var isAuthenticatedOrGuest: Bool { authSession != nil || isGuestMode }

    // Rest timer state
    var restRemainingSeconds: Int = 0
    var restTotalSeconds: Int = 90
    var isRestTimerRunning: Bool = false
    var activeNextSetPreview: NextSetPreview? = nil
    private var timerTask: Task<Void, Never>?

    var unit: WeightUnit { profile.unit }

    // Schema-safe local persistence (backward-compatible with v1/v2 JSON)
    private struct PersistedState: Codable {
        var schemaVersion: Int = 2
        var profile: UserProfile?
        var plans: [WorkoutDayPlan]?
        var activeDrafts: [DayOfWeek: [UUID: [SetDraft]]]?
        var sessions: [WorkoutSessionLog]
        var records: [PersonalRecord]
        var restDayChecklist: [String]

        init(
            schemaVersion: Int = 2,
            profile: UserProfile?,
            plans: [WorkoutDayPlan]?,
            activeDrafts: [DayOfWeek: [UUID: [SetDraft]]]? = nil,
            sessions: [WorkoutSessionLog],
            records: [PersonalRecord],
            restDayChecklist: [String]
        ) {
            self.schemaVersion = schemaVersion
            self.profile = profile
            self.plans = plans
            self.activeDrafts = activeDrafts
            self.sessions = sessions
            self.records = records
            self.restDayChecklist = restDayChecklist
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            schemaVersion = (try? c.decodeIfPresent(Int.self, forKey: .schemaVersion)) ?? 1
            profile = try? c.decodeIfPresent(UserProfile.self, forKey: .profile)
            plans = try? c.decodeIfPresent([WorkoutDayPlan].self, forKey: .plans)
            activeDrafts = try? c.decodeIfPresent([DayOfWeek: [UUID: [SetDraft]]].self, forKey: .activeDrafts)
            sessions = (try? c.decodeIfPresent([WorkoutSessionLog].self, forKey: .sessions)) ?? []
            records = (try? c.decodeIfPresent([PersonalRecord].self, forKey: .records)) ?? []
            restDayChecklist = (try? c.decodeIfPresent([String].self, forKey: .restDayChecklist)) ?? []
        }
    }

    private var storageURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("titanSplit_data.json")
    }

    init() {
        load()
        authSession = KeychainStore.load()
        if authSession == nil && profile.hasCompletedOnboarding {
            // Keep existing v2 local users signed in as guest rather than blocking them
            isGuestMode = true
        }
        resetDraftsIfNeeded()
    }

    // MARK: - Authentication & Cross-Device Cloud Sync

    func signUp(
        email: String,
        password: String,
        fullName: String,
        age: Int?,
        bodyWeight: Double?,
        heightCm: Double?,
        experienceLevel: ExperienceLevel
    ) async throws {
        let session = try await AuthService.shared.signUp(email: email, password: password, fullName: fullName)
        authSession = session
        isGuestMode = false

        // Fresh account state pre-filled with sign-up profile details
        profile = UserProfile(
            name: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
            email: session.email,
            age: age,
            bodyWeight: bodyWeight,
            heightCm: heightCm,
            experienceLevel: experienceLevel,
            hasCompletedOnboarding: false
        )
        plans = SplitTemplates.plans(for: .titanStrength6, goal: .strength, equipment: .fullGym)
        activeDrafts = [:]
        activeNotes = [:]
        sessions = []
        records = []
        restDayChecklist = []
        resetDraftsIfNeeded()
        save()
        await syncToCloudNow()
    }

    func signIn(email: String, password: String) async throws {
        let session = try await AuthService.shared.signIn(email: email, password: password)
        await finishSignIn(session: session)
    }

    #if os(iOS)
    func signInWithGoogle() async throws {
        let session = try await AuthService.shared.signInWithGoogle()
        await finishSignIn(session: session)
    }
    #endif

    private func finishSignIn(session: AuthSession) async {
        authSession = session
        isGuestMode = false
        syncStatus = .syncing

        if let remoteSnapshot = await CloudSyncService.shared.pull(for: session) {
            applySnapshot(remoteSnapshot)
            if profile.email.isEmpty { profile.email = session.email }
            if profile.name.isEmpty { profile.name = session.fullName }
            syncStatus = CloudConfig.isConfigured && session.provider != .localVault ? .synced(Date()) : .localOnly
            saveLocalOnly()
        } else {
            // First login on this account (e.g. brand-new Google Sign-In)
            profile = UserProfile(
                name: session.fullName,
                email: session.email,
                hasCompletedOnboarding: false
            )
            plans = SplitTemplates.plans(for: .titanStrength6, goal: .strength, equipment: .fullGym)
            activeDrafts = [:]
            sessions = []
            records = []
            restDayChecklist = []
            resetDraftsIfNeeded()
            save()
            await syncToCloudNow()
        }
    }

    func continueAsGuest() {
        isGuestMode = true
        syncStatus = .localOnly
    }

    func signOut() {
        stopRestTimer()
        cloudSyncTask?.cancel()
        AuthService.shared.signOut()
        authSession = nil
        isGuestMode = false
        syncStatus = .idle
        profile = UserProfile()
        plans = SplitTemplates.plans(for: .titanStrength6, goal: .strength, equipment: .fullGym)
        activeDrafts = [:]
        activeNotes = [:]
        sessions = []
        records = []
        restDayChecklist = []
        resetDraftsIfNeeded()
        saveLocalOnly()
    }

    func syncToCloudNow() async {
        guard let session = authSession else {
            syncStatus = .localOnly
            return
        }
        syncStatus = .syncing
        let snapshot = UserDataSnapshot(
            schemaVersion: 3,
            profile: profile,
            plans: plans,
            activeDrafts: activeDrafts,
            sessions: sessions,
            records: records,
            restDayChecklist: Array(restDayChecklist),
            updatedAt: Date()
        )
        do {
            syncStatus = try await CloudSyncService.shared.push(snapshot: snapshot, session: session)
        } catch {
            syncStatus = .error(error.localizedDescription)
        }
    }

    private func applySnapshot(_ snapshot: UserDataSnapshot) {
        if let savedProfile = snapshot.profile {
            profile = savedProfile
        }
        if let savedPlans = snapshot.plans, !savedPlans.isEmpty {
            plans = savedPlans
        }
        activeDrafts = snapshot.activeDrafts ?? [:]
        sessions = snapshot.sessions
        records = snapshot.records
        restDayChecklist = Set(snapshot.restDayChecklist)
        resetDraftsIfNeeded()
    }

    // MARK: - Onboarding & Profile

    func completeOnboarding(
        name: String,
        unit: WeightUnit,
        progressiveOverload: Bool,
        goal: TrainingGoal,
        daysPerWeek: Int,
        equipment: EquipmentProfile,
        template: SplitTemplateID,
        focusLifts: [String],
        startingPRs: [String: Double]
    ) {
        var newProfile = UserProfile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: profile.email,
            age: profile.age,
            bodyWeight: profile.bodyWeight,
            heightCm: profile.heightCm,
            experienceLevel: profile.experienceLevel,
            unit: unit,
            progressiveOverloadEnabled: progressiveOverload,
            goal: goal,
            trainingDaysPerWeek: daysPerWeek,
            equipment: equipment,
            splitTemplate: template,
            focusLifts: focusLifts.isEmpty ? SplitTemplates.defaultFocusLifts(for: template) : focusLifts,
            hasCompletedOnboarding: true
        )
        profile = newProfile

        var generatedPlans = SplitTemplates.plans(for: template, goal: goal, equipment: equipment, unit: unit)

        // Seed starting PRs and pre-fill prescribed top sets if user entered numbers
        var seededRecords: [PersonalRecord] = []
        for (liftName, weight) in startingPRs where weight > 0 {
            seededRecords.append(
                PersonalRecord(
                    exerciseName: liftName,
                    weightKg: weight,
                    reps: goal == .strength ? 3 : 8,
                    date: Date(),
                    estimated1RM: weight * (1.0 + Double(goal == .strength ? 3 : 8) / 30.0)
                )
            )
            // Update matching exercise's PR target
            for pIdx in generatedPlans.indices {
                for eIdx in generatedPlans[pIdx].exercises.indices where generatedPlans[pIdx].exercises[eIdx].name == liftName {
                    generatedPlans[pIdx].exercises[eIdx].prTargetKg = weight
                }
            }
        }

        if !seededRecords.isEmpty {
            records = seededRecords
        } else if records.isEmpty {
            records = SplitTemplates.defaultRecords(for: generatedPlans)
        }

        plans = generatedPlans
        activeDrafts = [:]
        todayReadiness = .normal
        resetDraftsIfNeeded()

        // Ensure focus lifts exist in plans
        if newProfile.focusLifts.isEmpty {
            newProfile.focusLifts = allExerciseNames.prefix(4).map { $0 }
            profile = newProfile
        }
        save()
    }

    func updateProfile(_ transform: (inout UserProfile) -> Void) {
        transform(&profile)
        save()
    }

    func applyTemplate(_ template: SplitTemplateID) {
        profile.splitTemplate = template
        profile.trainingDaysPerWeek = template.daysPerWeek
        plans = SplitTemplates.plans(for: template, goal: profile.goal, equipment: profile.equipment, unit: profile.unit)
        profile.focusLifts = SplitTemplates.defaultFocusLifts(for: template)
        activeDrafts = [:]
        todayReadiness = .normal
        resetDraftsIfNeeded()
        save()
    }

    func resetOnboarding() {
        profile.hasCompletedOnboarding = false
        save()
    }

    // MARK: - Split Editing

    func addExercise(
        to day: DayOfWeek,
        name: String,
        muscleTag: String,
        setsCount: Int,
        startingWeight: Double,
        reps: Int
    ) {
        guard let idx = plans.firstIndex(where: { $0.day == day }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let sets = (0..<max(1, setsCount)).map { i in
            SetDraft(weightKg: startingWeight + Double(i) * unit.stepIncrement, reps: reps)
        }
        let ex = ExercisePlan(
            name: trimmed,
            muscleTag: muscleTag.isEmpty ? plans[idx].muscleGroup : muscleTag,
            prescribedSets: sets,
            defaultRestSeconds: profile.goal.defaultRestSeconds
        )
        plans[idx].isRestDay = false
        plans[idx].exercises.append(ex)
        activeDrafts[day]?[ex.id] = sets
        save()
    }

    func deleteExercise(from day: DayOfWeek, exerciseId: UUID) {
        guard let idx = plans.firstIndex(where: { $0.day == day }) else { return }
        plans[idx].exercises.removeAll { $0.id == exerciseId }
        activeDrafts[day]?.removeValue(forKey: exerciseId)
        save()
    }

    // MARK: - Readiness Mode & PR Ramp

    func setReadiness(_ level: ReadinessLevel, for day: DayOfWeek) {
        todayReadiness = level
        let dayPlan = plan(for: day)
        var dayMap = activeDrafts[day] ?? [:]

        for ex in dayPlan.exercises {
            let current = dayMap[ex.id] ?? ex.prescribedSets
            let adjusted: [SetDraft] = current.enumerated().map { idx, set in
                // Never modify already-completed sets
                guard !set.isCompleted else { return set }
                let baseWeight = ex.prescribedSets.indices.contains(idx)
                    ? ex.prescribedSets[idx].weightKg
                    : set.weightKg
                var copy = set
                switch level {
                case .normal:
                    copy.weightKg = baseWeight
                case .fresh:
                    // PR Mode: nudge the final working set by +1 increment
                    if idx == current.count - 1 && !set.isWarmup {
                        copy.weightKg = baseWeight + unit.stepIncrement
                    } else {
                        copy.weightKg = baseWeight
                    }
                case .fatigued:
                    // Smart Back-Off: -10% rounded to nearest increment
                    let reduced = baseWeight * 0.90
                    copy.weightKg = Self.roundWeight(reduced, increment: unit.stepIncrement)
                }
                return copy
            }
            dayMap[ex.id] = adjusted
        }
        activeDrafts[day] = dayMap
    }

    func loadRampSets(_ steps: [RampStep], into exercise: ExercisePlan, on day: DayOfWeek) {
        let drafts = steps.map {
            SetDraft(weightKg: $0.weight, reps: $0.reps, isCompleted: false, isWarmup: $0.isWarmup)
        }
        var dayMap = activeDrafts[day] ?? [:]
        dayMap[exercise.id] = drafts
        activeDrafts[day] = dayMap
    }

    // MARK: - Plate Calculator & PR Ramp Helpers

    static func roundWeight(_ value: Double, increment: Double) -> Double {
        guard increment > 0 else { return value }
        return max(0, (value / increment).rounded() * increment)
    }

    static func platesPerSide(targetWeight: Double, unit: WeightUnit) -> (plates: [PlateBreakdown], remainder: Double) {
        let bar = unit.barbellWeight
        guard targetWeight > bar else { return ([], 0) }
        var perSide = (targetWeight - bar) / 2.0
        var result: [PlateBreakdown] = []

        for plate in unit.availablePlates {
            let count = Int(perSide / plate)
            if count > 0 {
                result.append(PlateBreakdown(plateWeight: plate, countPerSide: count))
                perSide -= Double(count) * plate
            }
        }
        return (result, max(0, perSide * 2.0))
    }

    static func formatPlatesSummary(for weight: Double, unit: WeightUnit) -> String {
        let breakdown = platesPerSide(targetWeight: weight, unit: unit)
        guard !breakdown.plates.isEmpty else { return "" }
        let parts = breakdown.plates.map { "\($0.countPerSide)×\($0.plateWeight.cleanWeight)" }
        return parts.joined(separator: " + ") + "/side"
    }

    static func prRampSets(targetPR: Double, unit: WeightUnit) -> [RampStep] {
        let bar = unit.barbellWeight
        let step = unit.stepIncrement
        let safeTarget = max(bar, targetPR)
        let percentages: [(String, Double, Int, Bool)] = [
            ("Warm-up 1", 0.50, 8, true),
            ("Warm-up 2", 0.65, 5, true),
            ("Feeler", 0.78, 3, true),
            ("Primer", 0.88, 2, false),
            ("PR Attempt", 1.00, 1, false)
        ]
        return percentages.map { label, pct, reps, warmup in
            let raw = max(bar, safeTarget * pct)
            let rounded = pct == 1.0 ? safeTarget : roundWeight(raw, increment: step)
            return RampStep(label: label, weight: rounded, reps: reps, isWarmup: warmup)
        }
    }

    // MARK: - Workout Logging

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
        save()

        if !wasCompleted && current[setIndex].isCompleted {
            startRestTimer(seconds: exercise.defaultRestSeconds, forDay: day, afterExercise: exercise)
        }
    }

    // MARK: - Voice / Siri AI Set Logging

    func activeExercise(for day: DayOfWeek = .today) -> (exercise: ExercisePlan, nextSetNumber: Int)? {
        let dayPlan = plan(for: day)
        guard !dayPlan.exercises.isEmpty else { return nil }
        for ex in dayPlan.exercises {
            let exSets = sets(for: day, exercise: ex)
            if let nextIdx = exSets.firstIndex(where: { !$0.isCompleted }) {
                return (ex, nextIdx + 1)
            }
        }
        let first = dayPlan.exercises[0]
        let count = sets(for: day, exercise: first).count
        return (first, count + 1)
    }

    func matchExercise(named query: String, on day: DayOfWeek = .today) -> ExercisePlan? {
        let exercises = plan(for: day).exercises
        guard let matchedName = VoiceSetParser.matchExerciseName(in: query, candidates: exercises.map(\.name)) else {
            return nil
        }
        return exercises.first(where: { $0.name == matchedName })
    }

    @discardableResult
    func logSetFromVoice(
        weight: Double,
        reps: Int,
        exercise: ExercisePlan,
        on day: DayOfWeek = .today
    ) -> (setNumber: Int, nextSet: NextSetPreview?) {
        var current = sets(for: day, exercise: exercise)
        let loggedSetNumber: Int
        if let nextIdx = current.firstIndex(where: { !$0.isCompleted }) {
            current[nextIdx].weightKg = weight
            current[nextIdx].reps = max(1, reps)
            current[nextIdx].isCompleted = true
            loggedSetNumber = nextIdx + 1
        } else {
            current.append(SetDraft(weightKg: weight, reps: max(1, reps), isCompleted: true))
            loggedSetNumber = current.count
        }

        var dayMap = activeDrafts[day] ?? [:]
        dayMap[exercise.id] = current
        activeDrafts[day] = dayMap
        selectedDay = day
        save()

        startRestTimer(seconds: exercise.defaultRestSeconds, forDay: day, afterExercise: exercise)
        return (loggedSetNumber, activeNextSetPreview)
    }

    func addSet(day: DayOfWeek, exercise: ExercisePlan) {
        var current = sets(for: day, exercise: exercise)
        let last = current.last ?? SetDraft(weightKg: 20, reps: profile.goal.defaultReps)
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
    func saveSession(for day: DayOfWeek) -> (session: WorkoutSessionLog, newPRs: [PersonalRecord], progressedLifts: [String]) {
        let dayPlan = plan(for: day)
        var progressedLifts: [String] = []

        let exerciseLogs: [CompletedExerciseLog] = dayPlan.exercises.compactMap { ex in
            let currentSets = sets(for: day, exercise: ex)
            guard currentSets.contains(where: \.isCompleted) else { return nil }
            return CompletedExerciseLog(
                exerciseName: ex.name,
                sets: currentSets,
                notes: ex.notes
            )
        }

        // Auto Progressive Overload: if enabled and all prescribed sets were completed, bump top set for next week
        if profile.progressiveOverloadEnabled,
           let planIdx = plans.firstIndex(where: { $0.day == day }) {
            for exIdx in plans[planIdx].exercises.indices {
                let ex = plans[planIdx].exercises[exIdx]
                let loggedSets = sets(for: day, exercise: ex)
                let allDone = !loggedSets.isEmpty && loggedSets.allSatisfy(\.isCompleted)
                if allDone, let lastIdx = plans[planIdx].exercises[exIdx].prescribedSets.indices.last {
                    let loggedTop = loggedSets.map(\.weightKg).max() ?? plans[planIdx].exercises[exIdx].prescribedSets[lastIdx].weightKg
                    let nextTarget = loggedTop + unit.stepIncrement
                    plans[planIdx].exercises[exIdx].prescribedSets[lastIdx].weightKg = nextTarget
                    progressedLifts.append("\(ex.name) → \(nextTarget.cleanWeight) \(unit.label)")
                }
            }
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

        activeDrafts[day] = nil
        activeNotes[day] = nil
        todayReadiness = .normal
        stopRestTimer()
        save()
        return (session, newPRs, progressedLifts)
    }

    func toggleRestItem(_ item: String) {
        if restDayChecklist.contains(item) {
            restDayChecklist.remove(item)
        } else {
            restDayChecklist.insert(item)
        }
        save()
    }

    // MARK: - Rest Timer & Live Activity

    func nextUncompletedSet(day: DayOfWeek, preferredExercise: ExercisePlan? = nil) -> NextSetPreview? {
        let dayPlan = plan(for: day)
        var orderedExercises: [ExercisePlan] = []

        if let preferred = preferredExercise,
           let idx = dayPlan.exercises.firstIndex(where: { $0.id == preferred.id }) {
            orderedExercises.append(contentsOf: dayPlan.exercises[idx...])
            if idx > 0 {
                orderedExercises.append(contentsOf: dayPlan.exercises[..<idx])
            }
        } else {
            orderedExercises = dayPlan.exercises
        }

        for ex in orderedExercises {
            let exSets = sets(for: day, exercise: ex)
            if let nextIdx = exSets.firstIndex(where: { !$0.isCompleted }) {
                let nextSet = exSets[nextIdx]
                return NextSetPreview(
                    exerciseName: ex.name,
                    setNumber: nextIdx + 1,
                    weightText: "\(nextSet.weightKg.cleanWeight) \(unit.label)",
                    reps: nextSet.reps,
                    platesSummary: Self.formatPlatesSummary(for: nextSet.weightKg, unit: unit)
                )
            }
        }
        return nil
    }

    func startRestTimer(
        seconds: Int,
        forDay day: DayOfWeek? = nil,
        afterExercise: ExercisePlan? = nil,
        keepExistingPreview: Bool = false
    ) {
        timerTask?.cancel()
        let targetDay = day ?? selectedDay
        restTotalSeconds = max(1, seconds)
        restRemainingSeconds = max(1, seconds)
        isRestTimerRunning = true

        if !keepExistingPreview || activeNextSetPreview == nil {
            activeNextSetPreview = nextUncompletedSet(day: targetDay, preferredExercise: afterExercise)
        }

        LiveActivityManager.shared.startOrUpdate(
            workoutTitle: plan(for: targetDay).muscleGroup,
            seconds: restRemainingSeconds,
            nextSet: activeNextSetPreview
        )

        timerTask = Task { [weak self] in
            while let self, !Task.isCancelled, self.restRemainingSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                self.restRemainingSeconds -= 1
            }
            if let self, self.restRemainingSeconds == 0 {
                self.isRestTimerRunning = false
                self.activeNextSetPreview = nil
                LiveActivityManager.shared.end()
            }
        }
    }

    func stopRestTimer() {
        timerTask?.cancel()
        timerTask = nil
        isRestTimerRunning = false
        restRemainingSeconds = 0
        activeNextSetPreview = nil
        LiveActivityManager.shared.end()
    }

    // MARK: - Derived Stats

    var allExerciseNames: [String] {
        var seen = Set<String>()
        var names: [String] = []
        for plan in plans {
            for ex in plan.exercises where !seen.contains(ex.name) {
                seen.insert(ex.name)
                names.append(ex.name)
            }
        }
        return names
    }

    var weeklyVolumeKg: Double {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessions.filter { $0.date >= weekAgo }.reduce(0) { $0 + $1.totalVolumeKg }
    }

    var weeklySessionsCount: Int {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessions.filter { $0.date >= weekAgo }.count
    }

    var trackedLiftNames: [String] {
        let focus = profile.focusLifts.filter { !($0.isEmpty) }
        return focus.isEmpty ? Array(allExerciseNames.prefix(4)) : focus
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
        records = SplitTemplates.defaultRecords(for: plans)
        save()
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
            return
        }
        if let savedProfile = state.profile {
            profile = savedProfile
        }
        if let savedPlans = state.plans, !savedPlans.isEmpty {
            plans = savedPlans
        }
        if let savedDrafts = state.activeDrafts {
            activeDrafts = savedDrafts
        }
        sessions = state.sessions
        records = state.records
        restDayChecklist = Set(state.restDayChecklist)
    }

    private func saveLocalOnly() {
        let state = PersistedState(
            schemaVersion: 2,
            profile: profile,
            plans: plans,
            activeDrafts: activeDrafts,
            sessions: sessions,
            records: records,
            restDayChecklist: Array(restDayChecklist)
        )
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    private func save() {
        saveLocalOnly()
        guard authSession != nil else { return }
        cloudSyncTask?.cancel()
        cloudSyncTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            await self?.syncToCloudNow()
        }
    }
}

// MARK: - Built-In Generic Split Templates

enum SplitTemplates {
    static let recoveryChecklist: [String] = [
        "10,000+ easy steps or light walk",
        "10 min hip flexor & hamstring mobility",
        "Hit daily protein target",
        "3–4 L water & electrolytes",
        "7.5–8 hours quality sleep"
    ]

    static func defaultFocusLifts(for template: SplitTemplateID) -> [String] {
        switch template {
        case .titanStrength6:
            return ["Deadlift", "Squats", "Flat Bench Press", "Barbell Row"]
        case .fullBody3:
            return ["Squats", "Flat Bench Press", "Deadlift", "Overhead Press"]
        case .upperLower4:
            return ["Flat Bench Press", "Squats", "Barbell Row", "Romanian Deadlift"]
        case .pplUpperLower5, .ppl6:
            return ["Flat Bench Press", "Squats", "Deadlift", "Lat Pulldown"]
        }
    }

    static func defaultRecords(for plans: [WorkoutDayPlan]) -> [PersonalRecord] {
        var recs: [PersonalRecord] = []
        for plan in plans {
            for ex in plan.exercises {
                if let pr = ex.prTargetKg {
                    recs.append(PersonalRecord(exerciseName: ex.name, weightKg: pr, reps: 1, date: Date(), estimated1RM: pr))
                }
            }
        }
        return recs
    }

    static func plans(
        for template: SplitTemplateID,
        goal: TrainingGoal,
        equipment: EquipmentProfile,
        unit: WeightUnit = .kg
    ) -> [WorkoutDayPlan] {
        let rest = goal.defaultRestSeconds
        let reps = goal.defaultReps
        let factor = unit == .lb ? 2.2 : 1.0
        func w(_ kg: Double) -> Double {
            WorkoutStore.roundWeight(kg * factor, increment: unit.stepIncrement)
        }
        func ex(_ name: String, _ tag: String, _ weights: [Double], reps r: Int? = nil, pr: Double? = nil, notes: String = "") -> ExercisePlan {
            let targetReps = r ?? reps
            let sets = weights.enumerated().map { idx, val in
                SetDraft(weightKg: w(val), reps: max(3, targetReps - idx))
            }
            return ExercisePlan(
                name: name,
                muscleTag: tag,
                prescribedSets: sets,
                notes: notes,
                prTargetKg: pr.map { w($0) },
                defaultRestSeconds: rest
            )
        }
        func restDay(_ day: DayOfWeek, _ subtitle: String = "Active Recovery & Mobility") -> WorkoutDayPlan {
            WorkoutDayPlan(
                day: day,
                muscleGroup: "Rest / Recovery",
                subtitle: subtitle,
                systemImage: "moon.stars.fill",
                accentHex: "#10B981",
                isRestDay: true,
                exercises: []
            )
        }

        let isDB = equipment == .dumbbellsOnly

        switch template {
        case .titanStrength6:
            return [
                WorkoutDayPlan(day: .mon, muscleGroup: "Legs", subtitle: "Quad & Hamstring Strength", systemImage: "figure.strengthtraining.traditional", accentHex: "#FF6B2C", exercises: [
                    ex(isDB ? "Goblet Squat" : "Squats", "Quads / Glutes", [40, 60, 80], pr: 100, notes: "Occasional 100 kg PR (3–4 reps)"),
                    ex("Front Leg Curls", "Quads", [60, 70, 80], reps: 12),
                    ex("Reverse Leg Curls", "Hamstrings", [50, 60, 70], reps: 12),
                    ex("Calf Raises", "Calves", [30, 40, 50], reps: 15)
                ]),
                WorkoutDayPlan(day: .tue, muscleGroup: "Back", subtitle: "Width & Mid-Back Thickness", systemImage: "figure.rower", accentHex: "#3B82F6", exercises: [
                    ex("Lat Pulldown", "Lats", [60, 70, 80], reps: 12),
                    ex("Seated Row", "Mid Back", [40, 50, 60], reps: 12),
                    ex(isDB ? "Dumbbell Row" : "Barbell Row", "Upper / Lower Back", [40, 60, 80], pr: 80)
                ]),
                WorkoutDayPlan(day: .wed, muscleGroup: "Chest", subtitle: "Pressing Power & Isolation", systemImage: "dumbbell.fill", accentHex: "#EF4444", exercises: [
                    ex(isDB ? "Flat Dumbbell Press" : "Flat Bench Press", "Mid Chest", [40, 60, 80], pr: 80),
                    ex("Incline Dumbbell Press", "Upper Chest", [20, 22.5, 25], reps: 10),
                    ex("Chest Fly", "Inner / Outer Chest", [40, 50, 60], reps: 12)
                ]),
                WorkoutDayPlan(day: .thu, muscleGroup: "Arms", subtitle: "Biceps, Forearms & Grip", systemImage: "hand.raised.fill", accentHex: "#8B5CF6", exercises: [
                    ex("Dumbbell Curl", "Biceps", [15, 18, 20], reps: 12),
                    ex("Hammer Curl", "Brachialis", [20, 23, 25], reps: 10),
                    ex("Reverse Grip Biceps Curl", "Brachioradialis", [10, 20, 25], reps: 12),
                    ex("Forearms", "Wrist Flexors", [30, 40, 50], reps: 15),
                    ex("Finger Extensors", "Grip Balance", [10], reps: 15, notes: "Single set to balance forearm extensors")
                ]),
                WorkoutDayPlan(day: .fri, muscleGroup: "Shoulders & Tris", subtitle: "Delts, Traps & Triceps", systemImage: "figure.arms.open", accentHex: "#F59E0B", exercises: [
                    ex("Dumbbell Shoulder Press", "Front / Side Delts", [18, 20, 22.5], reps: 10),
                    ex("Lateral Raises", "Side Delts", [8, 10, 12.5], reps: 15),
                    ex("Face Pullover", "Rear Delts / Posture", [30, 40, 50], reps: 15),
                    ex("Barbell Shrugs", "Traps", [40, 60, 80], reps: 12),
                    ex("Triceps Pushdown", "Triceps", [40, 50, 60], reps: 12)
                ]),
                restDay(.sat, "Recharge Before Deadlift Sunday"),
                WorkoutDayPlan(day: .sun, muscleGroup: "Posterior Chain", subtitle: "Deadlift Progression Ladder", systemImage: "flame.fill", accentHex: "#EC4899", exercises: [
                    ExercisePlan(
                        name: "Deadlift",
                        muscleTag: "Posterior Chain",
                        prescribedSets: [
                            SetDraft(weightKg: w(60), reps: 8, isWarmup: true),
                            SetDraft(weightKg: w(80), reps: 6, isWarmup: true),
                            SetDraft(weightKg: w(100), reps: 5, isWarmup: true),
                            SetDraft(weightKg: w(120), reps: 4),
                            SetDraft(weightKg: w(140), reps: 3),
                            SetDraft(weightKg: w(160), reps: 2),
                            SetDraft(weightKg: w(180), reps: 1)
                        ],
                        notes: "Warm-up ramp into heavy top sets",
                        prTargetKg: w(180),
                        defaultRestSeconds: 180
                    )
                ])
            ]

        case .fullBody3:
            return [
                WorkoutDayPlan(day: .mon, muscleGroup: "Full Body A", subtitle: "Squat & Push Focus", systemImage: "figure.strengthtraining.traditional", accentHex: "#FF6B2C", exercises: [
                    ex(isDB ? "Goblet Squat" : "Squats", "Quads / Glutes", [40, 55, 70], pr: 80),
                    ex(isDB ? "Flat Dumbbell Press" : "Flat Bench Press", "Chest", [40, 55, 70], pr: 80),
                    ex(isDB ? "Dumbbell Row" : "Barbell Row", "Back", [40, 50, 60]),
                    ex("Lateral Raises", "Shoulders", [8, 10, 12.5], reps: 12)
                ]),
                restDay(.tue),
                WorkoutDayPlan(day: .wed, muscleGroup: "Full Body B", subtitle: "Deadlift & Overhead Focus", systemImage: "flame.fill", accentHex: "#EC4899", exercises: [
                    ex(isDB ? "Dumbbell RDL" : "Deadlift", "Posterior Chain", [60, 80, 100], pr: 120),
                    ex("Overhead Press", "Shoulders", [30, 40, 45]),
                    ex("Lat Pulldown", "Lats", [50, 60, 70], reps: 10),
                    ex("Dumbbell Curl", "Biceps", [12.5, 15, 17.5], reps: 12)
                ]),
                restDay(.thu),
                WorkoutDayPlan(day: .fri, muscleGroup: "Full Body C", subtitle: "Hypertrophy & Accessories", systemImage: "dumbbell.fill", accentHex: "#3B82F6", exercises: [
                    ex("Incline Dumbbell Press", "Upper Chest", [17.5, 20, 22.5]),
                    ex("Romanian Deadlift", "Hamstrings", [50, 65, 80]),
                    ex("Seated Row", "Mid Back", [40, 50, 60]),
                    ex("Triceps Pushdown", "Triceps", [35, 45, 55], reps: 12)
                ]),
                restDay(.sat),
                restDay(.sun)
            ]

        case .upperLower4:
            return [
                WorkoutDayPlan(day: .mon, muscleGroup: "Upper Strength", subtitle: "Heavy Press & Pull", systemImage: "dumbbell.fill", accentHex: "#EF4444", exercises: [
                    ex(isDB ? "Flat Dumbbell Press" : "Flat Bench Press", "Chest", [45, 60, 75], pr: 80),
                    ex(isDB ? "Dumbbell Row" : "Barbell Row", "Back", [45, 60, 75], pr: 80),
                    ex("Overhead Press", "Shoulders", [30, 40, 45]),
                    ex("Lat Pulldown", "Lats", [55, 65, 75])
                ]),
                WorkoutDayPlan(day: .tue, muscleGroup: "Lower Strength", subtitle: "Squat & Posterior Chain", systemImage: "figure.strengthtraining.traditional", accentHex: "#FF6B2C", exercises: [
                    ex(isDB ? "Goblet Squat" : "Squats", "Quads / Glutes", [50, 70, 85], pr: 100),
                    ex("Romanian Deadlift", "Hamstrings", [60, 75, 90]),
                    ex("Front Leg Curls", "Quads", [55, 65, 75], reps: 12),
                    ex("Calf Raises", "Calves", [30, 40, 50], reps: 15)
                ]),
                restDay(.wed),
                WorkoutDayPlan(day: .thu, muscleGroup: "Upper Hypertrophy", subtitle: "Volume & Arms", systemImage: "figure.arms.open", accentHex: "#8B5CF6", exercises: [
                    ex("Incline Dumbbell Press", "Upper Chest", [20, 22.5, 25], reps: 10),
                    ex("Seated Row", "Mid Back", [45, 55, 65], reps: 10),
                    ex("Lateral Raises", "Side Delts", [8, 10, 12.5], reps: 15),
                    ex("Dumbbell Curl", "Biceps", [15, 17.5, 20], reps: 12),
                    ex("Triceps Pushdown", "Triceps", [40, 50, 60], reps: 12)
                ]),
                WorkoutDayPlan(day: .fri, muscleGroup: "Lower Hypertrophy", subtitle: "Deadlift & Leg Volume", systemImage: "flame.fill", accentHex: "#EC4899", exercises: [
                    ex("Deadlift", "Posterior Chain", [70, 95, 120], pr: 140),
                    ex("Reverse Leg Curls", "Hamstrings", [45, 55, 65], reps: 12),
                    ex("Front Leg Curls", "Quads", [55, 65, 75], reps: 12),
                    ex("Calf Raises", "Calves", [35, 45, 55], reps: 15)
                ]),
                restDay(.sat),
                restDay(.sun)
            ]

        case .pplUpperLower5:
            return [
                WorkoutDayPlan(day: .mon, muscleGroup: "Push", subtitle: "Chest, Shoulders & Triceps", systemImage: "dumbbell.fill", accentHex: "#EF4444", exercises: [
                    ex(isDB ? "Flat Dumbbell Press" : "Flat Bench Press", "Chest", [45, 60, 75], pr: 80),
                    ex("Dumbbell Shoulder Press", "Shoulders", [17.5, 20, 22.5]),
                    ex("Lateral Raises", "Side Delts", [8, 10, 12.5], reps: 15),
                    ex("Triceps Pushdown", "Triceps", [40, 50, 60], reps: 12)
                ]),
                WorkoutDayPlan(day: .tue, muscleGroup: "Pull", subtitle: "Back, Rear Delts & Biceps", systemImage: "figure.rower", accentHex: "#3B82F6", exercises: [
                    ex("Lat Pulldown", "Lats", [55, 65, 75]),
                    ex(isDB ? "Dumbbell Row" : "Barbell Row", "Mid Back", [45, 60, 75]),
                    ex("Face Pullover", "Rear Delts", [30, 40, 50], reps: 15),
                    ex("Hammer Curl", "Biceps", [17.5, 20, 22.5], reps: 12)
                ]),
                WorkoutDayPlan(day: .wed, muscleGroup: "Legs", subtitle: "Quads, Hamstrings & Calves", systemImage: "figure.strengthtraining.traditional", accentHex: "#FF6B2C", exercises: [
                    ex(isDB ? "Goblet Squat" : "Squats", "Quads / Glutes", [50, 70, 85], pr: 100),
                    ex("Reverse Leg Curls", "Hamstrings", [45, 55, 65], reps: 12),
                    ex("Front Leg Curls", "Quads", [55, 65, 75], reps: 12),
                    ex("Calf Raises", "Calves", [30, 40, 50], reps: 15)
                ]),
                restDay(.thu),
                WorkoutDayPlan(day: .fri, muscleGroup: "Upper", subtitle: "Incline Press & Pull Volume", systemImage: "figure.arms.open", accentHex: "#8B5CF6", exercises: [
                    ex("Incline Dumbbell Press", "Upper Chest", [20, 22.5, 25]),
                    ex("Seated Row", "Mid Back", [45, 55, 65]),
                    ex("Chest Fly", "Chest", [40, 50, 60], reps: 12),
                    ex("Dumbbell Curl", "Biceps", [15, 17.5, 20], reps: 12)
                ]),
                WorkoutDayPlan(day: .sat, muscleGroup: "Lower & Posterior", subtitle: "Deadlift & Leg Finishers", systemImage: "flame.fill", accentHex: "#EC4899", exercises: [
                    ex("Deadlift", "Posterior Chain", [70, 100, 130], pr: 150),
                    ex("Front Leg Curls", "Quads", [55, 65, 75], reps: 12),
                    ex("Calf Raises", "Calves", [35, 45, 55], reps: 15)
                ]),
                restDay(.sun)
            ]

        case .ppl6:
            return [
                WorkoutDayPlan(day: .mon, muscleGroup: "Push A", subtitle: "Heavy Bench & Delts", systemImage: "dumbbell.fill", accentHex: "#EF4444", exercises: [
                    ex(isDB ? "Flat Dumbbell Press" : "Flat Bench Press", "Chest", [45, 60, 75], pr: 80),
                    ex("Dumbbell Shoulder Press", "Shoulders", [17.5, 20, 22.5]),
                    ex("Lateral Raises", "Side Delts", [8, 10, 12.5], reps: 15),
                    ex("Triceps Pushdown", "Triceps", [40, 50, 60], reps: 12)
                ]),
                WorkoutDayPlan(day: .tue, muscleGroup: "Pull A", subtitle: "Width & Thickness", systemImage: "figure.rower", accentHex: "#3B82F6", exercises: [
                    ex("Lat Pulldown", "Lats", [55, 65, 75]),
                    ex(isDB ? "Dumbbell Row" : "Barbell Row", "Mid Back", [45, 60, 75], pr: 80),
                    ex("Face Pullover", "Rear Delts", [30, 40, 50], reps: 15),
                    ex("Dumbbell Curl", "Biceps", [15, 17.5, 20], reps: 12)
                ]),
                WorkoutDayPlan(day: .wed, muscleGroup: "Legs A", subtitle: "Quad Dominant", systemImage: "figure.strengthtraining.traditional", accentHex: "#FF6B2C", exercises: [
                    ex(isDB ? "Goblet Squat" : "Squats", "Quads / Glutes", [50, 70, 85], pr: 100),
                    ex("Front Leg Curls", "Quads", [55, 65, 75], reps: 12),
                    ex("Reverse Leg Curls", "Hamstrings", [45, 55, 65], reps: 12),
                    ex("Calf Raises", "Calves", [30, 40, 50], reps: 15)
                ]),
                WorkoutDayPlan(day: .thu, muscleGroup: "Push B", subtitle: "Incline & Isolation", systemImage: "figure.arms.open", accentHex: "#F59E0B", exercises: [
                    ex("Incline Dumbbell Press", "Upper Chest", [20, 22.5, 25]),
                    ex("Chest Fly", "Chest", [40, 50, 60], reps: 12),
                    ex("Lateral Raises", "Side Delts", [8, 10, 12.5], reps: 15),
                    ex("Triceps Pushdown", "Triceps", [40, 50, 60], reps: 12)
                ]),
                WorkoutDayPlan(day: .fri, muscleGroup: "Pull B", subtitle: "Posterior & Arms", systemImage: "hand.raised.fill", accentHex: "#8B5CF6", exercises: [
                    ex("Seated Row", "Mid Back", [45, 55, 65]),
                    ex("Lat Pulldown", "Lats", [55, 65, 75]),
                    ex("Hammer Curl", "Brachialis", [17.5, 20, 22.5], reps: 10),
                    ex("Barbell Shrugs", "Traps", [40, 60, 80], reps: 12)
                ]),
                WorkoutDayPlan(day: .sat, muscleGroup: "Legs B", subtitle: "Deadlift & Posterior Chain", systemImage: "flame.fill", accentHex: "#EC4899", exercises: [
                    ex("Deadlift", "Posterior Chain", [70, 100, 130], pr: 150),
                    ex("Reverse Leg Curls", "Hamstrings", [50, 60, 70], reps: 12),
                    ex("Calf Raises", "Calves", [35, 45, 55], reps: 15)
                ]),
                restDay(.sun)
            ]
        }
    }
}

extension Double {
    var cleanWeight: String {
        truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", self)
            : String(format: "%.1f", self)
    }
}
