import SwiftUI

struct SplitOverviewView: View {
    @Environment(WorkoutStore.self) private var store
    var onSelectDay: (DayOfWeek) -> Void
    @State private var addingDay: DayOfWeek?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    weeklySummaryRow

                    ForEach(store.plans) { plan in
                        let accent = Color(hex: plan.accentHex)
                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                store.selectedDay = plan.day
                                onSelectDay(plan.day)
                            } label: {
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
                            }
                            .buttonStyle(.plain)

                            if !plan.exercises.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(plan.exercises) { ex in
                                        HStack {
                                            Text(ex.name)
                                                .font(.caption)
                                                .foregroundStyle(.primary)
                                            Spacer()
                                            let weights = ex.prescribedSets.map(\.weightKg.cleanWeight).joined(separator: " / ")
                                            Text("\(weights) \(store.unit.label)")
                                                .font(.caption.monospacedDigit())
                                                .foregroundStyle(.secondary)

                                            Button {
                                                store.deleteExercise(from: plan.day, exerciseId: ex.id)
                                            } label: {
                                                Image(systemName: "minus.circle")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary.opacity(0.7))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .padding(.top, 2)
                            }

                            Button {
                                addingDay = plan.day
                            } label: {
                                Label("Add Exercise", systemImage: "plus.circle.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(accent)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 2)
                        }
                        .padding(14)
                        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(plan.day == .today ? accent.opacity(0.6) : Color.secondary.opacity(0.14), lineWidth: 1)
                        )
                    }
                }
                .padding(16)
            }
            .background(Color.primary.opacity(0.03))
            .navigationTitle("Weekly Split")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Menu {
                        ForEach(SplitTemplateID.allCases) { template in
                            Button {
                                store.applyTemplate(template)
                            } label: {
                                if store.profile.splitTemplate == template {
                                    Label(template.title, systemImage: "checkmark")
                                } else {
                                    Text(template.title)
                                }
                            }
                        }
                    } label: {
                        Label("Templates", systemImage: "rectangle.stack")
                            .font(.caption.bold())
                    }
                }
            }
            .sheet(item: $addingDay) { day in
                AddExerciseSheet(day: day)
            }
        }
    }

    private var weeklySummaryRow: some View {
        let activeDays = store.plans.filter { !$0.isRestDay && !$0.exercises.isEmpty }.count
        let totalSets = store.plans.reduce(0) { $0 + $1.totalPrescribedSets }
        let totalExercises = store.plans.reduce(0) { $0 + $1.exercises.count }

        return HStack(spacing: 12) {
            SummaryPill(title: "Training Days", value: "\(activeDays) / wk", color: .orange)
            SummaryPill(title: "Total Lifts", value: "\(totalExercises)", color: .blue)
            SummaryPill(title: "Weekly Sets", value: "\(totalSets)", color: .purple)
        }
    }
}

private struct AddExerciseSheet: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let day: DayOfWeek
    @State private var name = ""
    @State private var muscleTag = ""
    @State private var setsCount = 3
    @State private var startingWeight = "20"
    @State private var reps = 10

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise Details") {
                    TextField("Exercise Name (e.g. Bulgarian Split Squat)", text: $name)
                    TextField("Muscle Group (optional)", text: $muscleTag)
                }
                Section("Starting Target") {
                    Stepper("Sets: \(setsCount)", value: $setsCount, in: 1...8)
                    Stepper("Reps: \(reps)", value: $reps, in: 1...30)
                    HStack {
                        Text("Start Weight (\(store.unit.label))")
                        Spacer()
                        TextField("20", text: $startingWeight)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                    }
                }
            }
            .navigationTitle("Add to \(day.shortName)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let w = Double(startingWeight) ?? 20
                        store.addExercise(
                            to: day,
                            name: name,
                            muscleTag: muscleTag,
                            setsCount: setsCount,
                            startingWeight: w,
                            reps: reps
                        )
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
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
