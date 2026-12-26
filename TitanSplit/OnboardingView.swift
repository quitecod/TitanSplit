import SwiftUI

struct OnboardingView: View {
    @Environment(WorkoutStore.self) private var store

    @State private var step: Int = 0
    @State private var name: String = ""
    @State private var unit: WeightUnit = .kg
    @State private var progressiveOverload: Bool = true
    @State private var goal: TrainingGoal = .strength
    @State private var daysPerWeek: Int = 6
    @State private var equipment: EquipmentProfile = .fullGym
    @State private var selectedTemplate: SplitTemplateID = .titanStrength6
    @State private var selectedFocusLifts: Set<String> = ["Deadlift", "Squats", "Flat Bench Press", "Barbell Row"]
    @State private var startingPRInputs: [String: String] = [:]

    private let totalSteps = 5

    private var previewPlans: [WorkoutDayPlan] {
        SplitTemplates.plans(for: selectedTemplate, goal: goal, equipment: equipment, unit: unit)
    }

    private var availableLifts: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for plan in previewPlans {
            for ex in plan.exercises where !seen.contains(ex.name) {
                seen.insert(ex.name)
                result.append(ex.name)
            }
        }
        return result
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Progress Bar
            VStack(spacing: 10) {
                HStack {
                    if step > 0 {
                        Button {
                            withAnimation(.snappy) { step -= 1 }
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(.secondary)
                    } else {
                        Text("TitanSplit")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)
                    }

                    Spacer()

                    Text("Step \(step + 1) of \(totalSteps)")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: Double(step + 1), total: Double(totalSteps))
                    .tint(.orange)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    switch step {
                    case 0: stepWelcomeAndOverload
                    case 1: stepGoal
                    case 2: stepScheduleAndEquipment
                    case 3: stepSplitPicker
                    default: stepFocusLifts
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }

            // Bottom CTA
            VStack(spacing: 10) {
                Button {
                    if step < totalSteps - 1 {
                        if step == 2 {
                            syncRecommendedTemplate()
                        }
                        if step == 3 {
                            selectedFocusLifts = Set(SplitTemplates.defaultFocusLifts(for: selectedTemplate))
                        }
                        withAnimation(.snappy) { step += 1 }
                    } else {
                        finishOnboarding()
                    }
                } label: {
                    Text(step == totalSteps - 1 ? "Start Training" : "Continue")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.orange, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                if step == totalSteps - 1 {
                    Button("Skip starting PRs") {
                        startingPRInputs = [:]
                        finishOnboarding()
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 20)
            .background(.ultraThinMaterial)
        }
        .onAppear {
            if name.isEmpty && !store.profile.name.isEmpty {
                name = store.profile.name
            }
        }
    }

    // MARK: - Step 1: Welcome, Units & Progressive Overload

    private var stepWelcomeAndOverload: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Chase PRs Without the Bloat")
                    .font(.title2.bold())
                Text("Set up your training style in under a minute. Everything stays private and editable anytime.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Progressive Overload Toggle Card (Right at the start!)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.up.right.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto Progressive Overload")
                            .font(.headline)
                        Text("Recommended for steady PRs")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    Spacer()
                    Toggle("", isOn: $progressiveOverload)
                        .labelsHidden()
                        .tint(.orange)
                }

                Text("When you finish all prescribed sets on an exercise, TitanSplit automatically bumps your next week's top set by +\(unit.stepIncrement.cleanWeight) \(unit.label).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.orange.opacity(progressiveOverload ? 0.5 : 0.15), lineWidth: 1.2)
            )

            // Weight Unit Picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Weight Unit")
                    .font(.subheadline.bold())
                Picker("Unit", selection: $unit) {
                    Text("Kilograms (kg)").tag(WeightUnit.kg)
                    Text("Pounds (lb)").tag(WeightUnit.lb)
                }
                .pickerStyle(.segmented)
            }

            // Optional Name
            VStack(alignment: .leading, spacing: 8) {
                Text("First Name (Optional)")
                    .font(.subheadline.bold())
                TextField("e.g. Balwant", text: $name)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    // MARK: - Step 2: Goal

    private var stepGoal: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("What's your main goal?")
                .font(.title2.bold())
            Text("This tunes your default rep ranges and rest timers.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(TrainingGoal.allCases) { item in
                let isSelected = goal == item
                Button {
                    goal = item
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: item.systemImage)
                            .font(.title3)
                            .foregroundStyle(isSelected ? .white : .orange)
                            .frame(width: 42, height: 42)
                            .background(isSelected ? Color.orange : Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(item.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isSelected ? .orange : .secondary)
                    }
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isSelected ? Color.orange : Color.secondary.opacity(0.18), lineWidth: isSelected ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Step 3: Days & Equipment

    private var stepScheduleAndEquipment: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Schedule & Equipment")
                    .font(.title2.bold())
                Text("We'll recommend the best split for your week.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Training Days per Week")
                    .font(.subheadline.bold())

                HStack(spacing: 10) {
                    ForEach([3, 4, 5, 6], id: \.self) { count in
                        let isSelected = daysPerWeek == count
                        Button {
                            daysPerWeek = count
                        } label: {
                            VStack(spacing: 2) {
                                Text("\(count)")
                                    .font(.title3.bold())
                                Text("days")
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(isSelected ? Color.orange : Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(isSelected ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Equipment Access")
                    .font(.subheadline.bold())

                ForEach(EquipmentProfile.allCases) { eq in
                    let isSelected = equipment == eq
                    Button {
                        equipment = eq
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: eq.systemImage)
                                .foregroundStyle(isSelected ? .orange : .secondary)
                                .frame(width: 28)
                            Text(eq.title)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? .orange : .secondary)
                        }
                        .padding(14)
                        .background(.background, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? Color.orange : Color.secondary.opacity(0.18), lineWidth: isSelected ? 2 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Step 4: Split Picker

    private var stepSplitPicker: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Choose Your Starting Split")
                .font(.title2.bold())
            Text("You can add, rename, or remove any exercise anytime in the Split tab.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(SplitTemplateID.allCases) { template in
                let isSelected = selectedTemplate == template
                let matchesDays = template.daysPerWeek == daysPerWeek

                Button {
                    selectedTemplate = template
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(template.title)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            if matchesDays {
                                Text("MATCH")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.18), in: Capsule())
                                    .foregroundStyle(.orange)
                            }
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? .orange : .secondary)
                        }
                        Text(template.tagline)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isSelected ? Color.orange : Color.secondary.opacity(0.18), lineWidth: isSelected ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Step 5: Focus Lifts & Starting PRs

    private var stepFocusLifts: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Pin Your Focus Lifts")
                .font(.title2.bold())
            Text("Select up to 4 lifts to chart on your Progress tab. Optionally enter your current top weight (\(unit.label)).")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(availableLifts.prefix(8), id: \.self) { lift in
                let isPinned = selectedFocusLifts.contains(lift)
                HStack(spacing: 12) {
                    Button {
                        if isPinned {
                            selectedFocusLifts.remove(lift)
                        } else if selectedFocusLifts.count < 4 {
                            selectedFocusLifts.insert(lift)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: isPinned ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isPinned ? .orange : .secondary)
                            Text(lift)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    if isPinned {
                        TextField("PR \(unit.label)", text: Binding(
                            get: { startingPRInputs[lift] ?? "" },
                            set: { startingPRInputs[lift] = $0 }
                        ))
                        .multilineTextAlignment(.trailing)
                        .frame(width: 78)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    }
                }
                .padding(12)
                .background(.background, in: RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isPinned ? Color.orange.opacity(0.45) : Color.secondary.opacity(0.14), lineWidth: 1)
                )
            }
        }
    }

    // MARK: - Helpers

    private func syncRecommendedTemplate() {
        switch daysPerWeek {
        case 3: selectedTemplate = .fullBody3
        case 4: selectedTemplate = .upperLower4
        case 5: selectedTemplate = .pplUpperLower5
        default: selectedTemplate = goal == .strength ? .titanStrength6 : .ppl6
        }
    }

    private func finishOnboarding() {
        var parsedPRs: [String: Double] = [:]
        for (lift, text) in startingPRInputs {
            if let val = Double(text.trimmingCharacters(in: .whitespaces)), val > 0 {
                parsedPRs[lift] = val
            }
        }
        store.completeOnboarding(
            name: name,
            unit: unit,
            progressiveOverload: progressiveOverload,
            goal: goal,
            daysPerWeek: daysPerWeek,
            equipment: equipment,
            template: selectedTemplate,
            focusLifts: Array(selectedFocusLifts),
            startingPRs: parsedPRs
        )
    }
}
