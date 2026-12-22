import SwiftUI

struct SplitOverviewView: View {
    @Environment(WorkoutStore.self) private var store
    var onSelectDay: (DayOfWeek) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    weeklySummaryRow

                    ForEach(store.plans) { plan in
                        let accent = Color(hex: plan.accentHex)
                        Button {
                            store.selectedDay = plan.day
                            onSelectDay(plan.day)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(accent.opacity(0.16))
                                        Image(systemName: plan.systemImage)
                                            .font(.headline)
                                            .foregroundStyle(accent)
                                    }
                                    .frame(width: 44, height: 44)

                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(plan.day.shortName.uppercased())
                                                .font(.caption.bold())
                                                .foregroundStyle(accent)
                                            if plan.day == .today {
                                                Text("TODAY")
                                                    .font(.caption2.bold())
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(accent, in: Capsule())
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                        Text(plan.muscleGroup)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(plan.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    if !plan.isRestDay {
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("\(plan.totalPrescribedSets) sets")
                                                .font(.caption.bold())
                                                .foregroundStyle(.primary)
                                            Text("\(plan.exercises.count) lifts")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Image(systemName: "chevron.right")
                                        .font(.caption.bold())
                                        .foregroundStyle(.tertiary)
                                }

                                if !plan.exercises.isEmpty {
                                    VStack(alignment: .leading, spacing: 4) {
                                        ForEach(plan.exercises) { ex in
                                            HStack {
                                                Text(ex.name)
                                                    .font(.caption)
                                                    .foregroundStyle(.primary)
                                                Spacer()
                                                let weights = ex.prescribedSets.map(\.weightKg.cleanWeight).joined(separator: " / ")
                                                Text("\(weights) kg")
                                                    .font(.caption.monospacedDigit())
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                    .padding(.top, 2)
                                }
                            }
                            .padding(14)
                            .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(plan.day == .today ? accent.opacity(0.6) : Color.secondary.opacity(0.14), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Color.primary.opacity(0.03))
            .navigationTitle("Weekly Split")
        }
    }

    private var weeklySummaryRow: some View {
        let totalSets = store.plans.reduce(0) { $0 + $1.totalPrescribedSets }
        let totalExercises = store.plans.reduce(0) { $0 + $1.exercises.count }

        return HStack(spacing: 12) {
            SummaryPill(title: "Training Days", value: "6 / wk", color: .orange)
            SummaryPill(title: "Total Lifts", value: "\(totalExercises)", color: .blue)
            SummaryPill(title: "Weekly Sets", value: "\(totalSets)", color: .purple)
        }
    }
}

private struct SummaryPill: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.monospacedDigit().bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
    }
}
