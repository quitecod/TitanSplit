import Charts
import SwiftUI

struct ProgressTrackerView: View {
    @Environment(WorkoutStore.self) private var store
    @State private var selectedLift: String = ""
    @State private var showSettings = false

    private var activeLift: String {
        if !selectedLift.isEmpty && store.trackedLiftNames.contains(selectedLift) {
            return selectedLift
        }
        return store.trackedLiftNames.first ?? "Deadlift"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    kpiRow
                    prWallSection
                    liftChartSection
                    weeklyVolumeChartSection
                    coachingInsightsSection
                    recentHistorySection
                }
                .padding(16)
            }
            .background(Color.primary.opacity(0.03))
            .navigationTitle("Progress")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    HStack(spacing: 12) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }

                        if !store.sessions.isEmpty {
                            Button("Clear History", systemImage: "trash", role: .destructive) {
                                store.clearAllHistory()
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
            }
            .onAppear {
                if selectedLift.isEmpty {
                    selectedLift = store.trackedLiftNames.first ?? ""
                }
            }
        }
    }

    private var kpiRow: some View {
        let targetDays = max(1, store.plans.filter { !$0.isRestDay && !$0.exercises.isEmpty }.count)
        return HStack(spacing: 12) {
            MetricCard(
                title: "7-Day Volume",
                value: "\(store.weeklyVolumeKg.cleanWeight) \(store.unit.label)",
                icon: "scalemass.fill",
                color: .orange
            )
            MetricCard(
                title: "Workouts (7d)",
                value: "\(store.weeklySessionsCount) / \(targetDays)",
                icon: "flame.fill",
                color: .pink
            )
        }
    }

    private var prWallSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Personal Records")
                .font(.headline)

            if store.records.isEmpty {
                Text("Log your first session to start populating your PR Wall.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(store.records.sorted(by: { $0.weightKg > $1.weightKg }).prefix(6)) { record in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: "trophy.fill")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                                Spacer()
                                Text("e1RM \(record.estimated1RM.cleanWeight)")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text(record.exerciseName)
                                .font(.caption.bold())
                                .lineLimit(1)
                            Text("\(record.weightKg.cleanWeight) \(store.unit.label) × \(record.reps)")
                                .font(.subheadline.monospacedDigit().bold())
                                .foregroundStyle(.primary)
                        }
                        .padding(12)
                        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    private var liftChartSection: some View {
        let points = store.historyPoints(for: activeLift)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Lift Progression")
                    .font(.headline)
                Spacer()
                Picker("Lift", selection: Binding(
                    get: { activeLift },
                    set: { selectedLift = $0 }
                )) {
                    ForEach(store.trackedLiftNames, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .pickerStyle(.menu)
            }

            if points.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Log \(activeLift) sessions to plot your top weight & estimated 1RM.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 140)
                .padding()
                .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Chart {
                    ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                        AreaMark(
                            x: .value("Date", point.date),
                            y: .value("Top Weight", point.topWeight)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.orange.opacity(0.28), Color.orange.opacity(0.0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Top Weight", point.topWeight)
                        )
                        .foregroundStyle(.orange)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("Date", point.date),
                            y: .value("Top Weight", point.topWeight)
                        )
                        .foregroundStyle(.orange)
                        .annotation(position: .top, spacing: 4) {
                            Text(point.topWeight.cleanWeight)
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartYAxisLabel(store.unit.label)
                .frame(height: 190)
                .padding(14)
                .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var weeklyVolumeChartSection: some View {
        let weeks = store.weeklyVolumeHistory
        return VStack(alignment: .leading, spacing: 10) {
            Text("Weekly Total Volume")
                .font(.headline)

            if weeks.isEmpty {
                Text("Complete workouts to see your weekly volume trend.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Chart {
                    ForEach(Array(weeks.enumerated()), id: \.offset) { _, item in
                        BarMark(
                            x: .value("Week", item.weekStart, unit: .weekOfYear),
                            y: .value("Volume", item.volumeKg)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.orange, .pink],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .cornerRadius(6)
                    }
                }
                .chartYAxisLabel(store.unit.label)
                .frame(height: 160)
                .padding(14)
                .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var coachingInsightsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Training Intelligence")
                .font(.headline)

            InsightRow(
                icon: "arrow.up.right.circle.fill",
                color: .orange,
                title: store.profile.progressiveOverloadEnabled
                    ? "Auto Progressive Overload is ON"
                    : "Auto Progressive Overload is OFF",
                detail: store.profile.progressiveOverloadEnabled
                    ? "Finishing all sets on a lift automatically bumps next week's top set by +\(store.unit.stepIncrement.cleanWeight) \(store.unit.label)."
                    : "Enable Auto Progressive Overload in Settings to automatically bump weights when you complete all sets."
            )
            InsightRow(
                icon: "bolt.heart.fill",
                color: .blue,
                title: "Readiness-Adjusted Sessions",
                detail: "Use the Fresh / Normal / Fatigued bar in the Today tab to switch between PR Mode and -10% Back-Off weights."
            )
        }
    }

    private var recentHistorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Sessions")
                .font(.headline)

            if store.sessions.isEmpty {
                Text("No completed workouts yet. Finish a session in the Today tab to start building your history.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                ForEach(store.sessions.prefix(8)) { session in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(session.day.shortName) • \(session.muscleGroup)")
                                .font(.subheadline.bold())
                            Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(session.totalVolumeKg.cleanWeight) \(store.unit.label)")
                                .font(.subheadline.monospacedDigit().bold())
                            Text("\(session.completedSetCount) sets")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(12)
                    .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
    }
}

private struct SettingsSheet: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Account & Cloud Sync") {
                    if let session = store.authSession {
                        HStack {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.email)
                                    .font(.subheadline.bold())
                                Text(store.syncStatus.label)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button {
                            Task { await store.syncToCloudNow() }
                        } label: {
                            Label("Sync Backup Now", systemImage: "arrow.triangle.2.circlepath")
                        }

                        Button("Sign Out", role: .destructive) {
                            dismiss()
                            store.signOut()
                        }
                    } else {
                        Text("Offline Guest Mode — sign in with Gmail to back up and restore your data on another iPhone.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Button("Sign In / Create Account") {
                            dismiss()
                            store.signOut()
                        }
                    }
                }

                Section("Profile") {
                    TextField("First Name", text: Binding(
                        get: { store.profile.name },
                        set: { val in store.updateProfile { $0.name = val } }
                    ))

                    Picker("Experience", selection: Binding(
                        get: { store.profile.experienceLevel },
                        set: { val in store.updateProfile { $0.experienceLevel = val } }
                    )) {
                        ForEach(ExperienceLevel.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }

                    Picker("Weight Unit", selection: Binding(
                        get: { store.profile.unit },
                        set: { val in store.updateProfile { $0.unit = val } }
                    )) {
                        Text("Kilograms (kg)").tag(WeightUnit.kg)
                        Text("Pounds (lb)").tag(WeightUnit.lb)
                    }

                    Picker("Training Goal", selection: Binding(
                        get: { store.profile.goal },
                        set: { val in store.updateProfile { $0.goal = val } }
                    )) {
                        ForEach(TrainingGoal.allCases) { goal in
                            Text(goal.title).tag(goal)
                        }
                    }
                }

                Section("Progression") {
                    Toggle("Auto Progressive Overload", isOn: Binding(
                        get: { store.profile.progressiveOverloadEnabled },
                        set: { val in store.updateProfile { $0.progressiveOverloadEnabled = val } }
                    ))
                    .tint(.orange)
                }

                Section {
                    Button("Re-run Onboarding Wizard") {
                        dismiss()
                        store.resetOnboarding()
                    }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.title3.monospacedDigit().bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
    }
}

private struct InsightRow: View {
    let icon: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.headline)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
    }
}
