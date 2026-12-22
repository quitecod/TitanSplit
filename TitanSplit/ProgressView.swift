import Charts
import SwiftUI

struct ProgressTrackerView: View {
    @Environment(WorkoutStore.self) private var store
    @State private var selectedLift = "Deadlift"
    @State private var showServerSettings = false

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
                            showServerSettings = true
                        } label: {
                            Label(store.syncStatus, systemImage: store.syncStatus == "Synced" ? "icloud.fill" : "server.rack")
                                .font(.caption.bold())
                        }

                        if !store.sessions.isEmpty {
                            Button("Clear History", systemImage: "trash", role: .destructive) {
                                store.clearAllHistory()
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showServerSettings) {
                ServerSettingsSheet()
            }
        }
    }

    private var kpiRow: some View {
        HStack(spacing: 12) {
            MetricCard(
                title: "7-Day Volume",
                value: "\(store.weeklyVolumeKg.cleanWeight) kg",
                icon: "scalemass.fill",
                color: .orange
            )
            MetricCard(
                title: "Workouts (7d)",
                value: "\(store.weeklySessionsCount) / 6",
                icon: "flame.fill",
                color: .pink
            )
        }
    }

    private var prWallSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Personal Records")
                .font(.headline)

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
                        Text("\(record.weightKg.cleanWeight) kg × \(record.reps)")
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

    private var liftChartSection: some View {
        let points = store.historyPoints(for: selectedLift)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Lift Progression")
                    .font(.headline)
                Spacer()
                Picker("Lift", selection: $selectedLift) {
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
                    Text("Log \(selectedLift) sessions to plot your top weight & estimated 1RM.")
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
                            y: .value("Top Weight (kg)", point.topWeight)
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
                            y: .value("Top Weight (kg)", point.topWeight)
                        )
                        .foregroundStyle(.orange)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("Date", point.date),
                            y: .value("Top Weight (kg)", point.topWeight)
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
                .chartYAxisLabel("kg")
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
                            y: .value("Volume (kg)", item.volumeKg)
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
                .chartYAxisLabel("kg")
                .frame(height: 160)
                .padding(14)
                .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var coachingInsightsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Split Optimization Ideas")
                .font(.headline)

            InsightRow(
                icon: "exclamationmark.triangle.fill",
                color: .orange,
                title: "Sun Deadlift → Mon Squat Recovery",
                detail: "Back-to-back axial loading can limit squat depth and lower-back recovery. Consider swapping Tue Back or moving Rest to Mon."
            )
            InsightRow(
                icon: "arrow.up.right.circle.fill",
                color: .blue,
                title: "Track Reps + RPE Alongside kg",
                detail: "Progressive overload works best when you hit the top of your rep range (e.g., 3×8 at 80 kg) before bumping by 2.5 kg."
            )
            InsightRow(
                icon: "figure.walk",
                color: .green,
                title: "Warm-up vs Working Sets on Deadlift",
                detail: "60/80/100 kg are tagged as warm-ups so your session volume reflects true working sets (120–180 kg)."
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
                            Text("\(session.totalVolumeKg.cleanWeight) kg")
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

struct ServerSettingsSheet: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var baseURL: String = UserDefaults.standard.string(forKey: APIClient.baseURLKey) ?? APIClient.defaultBaseURL
    @State private var apiKey: String = UserDefaults.standard.string(forKey: APIClient.apiKeyStorageKey) ?? ""
    @State private var statusMessage: String = ""
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Render Backend URL") {
                    TextField("Paste your Render Web Service URL", text: $baseURL)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        #endif

                    SecureField("API Key (optional)", text: $apiKey)
                }

                Section {
                    Button {
                        saveSettings()
                        Task {
                            isTesting = true
                            defer { isTesting = false }
                            do {
                                let health = try await store.api.checkHealth()
                                statusMessage = "Connected (\(health.db ?? health.status))"
                                await store.syncFromServer()
                            } catch {
                                statusMessage = error.localizedDescription
                            }
                        }
                    } label: {
                        HStack {
                            Text("Test & Sync Now")
                            Spacer()
                            if isTesting {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isTesting)

                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Server Sync")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveSettings()
                        Task { await store.syncFromServer() }
                        dismiss()
                    }
                }
            }
        }
    }

    private func saveSettings() {
        UserDefaults.standard.set(baseURL.trimmingCharacters(in: .whitespacesAndNewlines), forKey: APIClient.baseURLKey)
        UserDefaults.standard.set(apiKey.trimmingCharacters(in: .whitespacesAndNewlines), forKey: APIClient.apiKeyStorageKey)
    }
}

