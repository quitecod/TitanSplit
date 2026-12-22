import SwiftUI

struct PlateCalculatorSheet: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let day: DayOfWeek
    let exercise: ExercisePlan

    @State private var targetWeight: Double

    init(day: DayOfWeek, exercise: ExercisePlan, initialTarget: Double) {
        self.day = day
        self.exercise = exercise
        _targetWeight = State(initialValue: initialTarget)
    }

    private var breakdown: (plates: [PlateBreakdown], remainder: Double) {
        WorkoutStore.platesPerSide(targetWeight: targetWeight, unit: store.unit)
    }

    private var rampSteps: [RampStep] {
        WorkoutStore.prRampSets(targetPR: targetWeight, unit: store.unit)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // Target Weight Stepper
                    VStack(spacing: 10) {
                        Text(exercise.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 18) {
                            Button {
                                targetWeight = max(store.unit.barbellWeight, targetWeight - store.unit.stepIncrement)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.orange)
                            }
                            .buttonStyle(.plain)

                            VStack(spacing: 2) {
                                Text("\(targetWeight.cleanWeight) \(store.unit.label)")
                                    .font(.largeTitle.monospacedDigit().bold())
                                Text("Includes \(store.unit.barbellWeight.cleanWeight) \(store.unit.label) barbell")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Button {
                                targetWeight += store.unit.stepIncrement
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.orange)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(18)
                    .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // Plates Per Side Visual
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Plates Per Side")
                            .font(.headline)

                        if breakdown.plates.isEmpty {
                            Text("Empty barbell (\(store.unit.barbellWeight.cleanWeight) \(store.unit.label)) — add weight to see plate breakdown.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            // Visual plate sleeve
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.secondary.opacity(0.45))
                                    .frame(width: 24, height: 10)

                                ForEach(breakdown.plates, id: \.plateWeight) { item in
                                    ForEach(0..<item.countPerSide, id: \.self) { _ in
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(plateColor(for: item.plateWeight))
                                            .frame(width: 18, height: plateHeight(for: item.plateWeight))
                                            .overlay(
                                                Text(item.plateWeight.cleanWeight)
                                                    .font(.system(size: 8, weight: .bold))
                                                    .foregroundStyle(.white)
                                                    .rotationEffect(.degrees(-90))
                                                    .fixedSize()
                                            )
                                    }
                                }

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.secondary.opacity(0.45))
                                    .frame(maxWidth: .infinity, maxHeight: 8)
                            }
                            .frame(height: 68)
                            .padding(.vertical, 4)

                            // Exact pill breakdown
                            HStack(spacing: 8) {
                                ForEach(breakdown.plates, id: \.plateWeight) { item in
                                    Text("\(item.countPerSide)× \(item.plateWeight.cleanWeight) \(store.unit.label)")
                                        .font(.caption.monospacedDigit().bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(plateColor(for: item.plateWeight).opacity(0.16), in: Capsule())
                                        .foregroundStyle(plateColor(for: item.plateWeight))
                                }
                            }

                            if breakdown.remainder > 0.01 {
                                Text("Unmatched remainder: \(breakdown.remainder.cleanWeight) \(store.unit.label)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // PR Blueprint & Auto-Ramp Ladder
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("PR Ramp Blueprint")
                                .font(.headline)
                            Spacer()
                            Text("5-set ladder")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        ForEach(rampSteps) { step in
                            HStack {
                                Text(step.label)
                                    .font(.subheadline.weight(step.isWarmup ? .regular : .bold))
                                    .foregroundStyle(step.isWarmup ? .secondary : .primary)
                                Spacer()
                                Text("\(step.weight.cleanWeight) \(store.unit.label) × \(step.reps)")
                                    .font(.subheadline.monospacedDigit().bold())
                                    .foregroundStyle(step.label == "PR Attempt" ? .orange : .primary)
                            }
                            .padding(.vertical, 4)
                        }

                        Button {
                            store.loadRampSets(rampSteps, into: exercise, on: day)
                            dismiss()
                        } label: {
                            Label("Load Ramp into Today's Sets", systemImage: "flame.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.orange, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .padding(16)
                    .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(16)
            }
            .background(Color.primary.opacity(0.03))
            .navigationTitle("Plates & PR Ramp")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func plateColor(for weight: Double) -> Color {
        if store.unit == .kg {
            switch weight {
            case 20: return .blue
            case 15: return .yellow
            case 10: return .green
            case 5: return .orange
            default: return .gray
            }
        } else {
            switch weight {
            case 45: return .blue
            case 35: return .yellow
            case 25: return .green
            case 10: return .orange
            default: return .gray
            }
        }
    }

    private func plateHeight(for weight: Double) -> CGFloat {
        let maxPlate = store.unit == .kg ? 20.0 : 45.0
        let ratio = min(1.0, max(0.45, weight / maxPlate))
        return 62 * ratio
    }
}
