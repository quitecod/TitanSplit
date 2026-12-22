import SwiftUI

struct TodayWorkoutView: View {
    @Environment(WorkoutStore.self) private var store
    @State private var showSavedBanner = false
    @State private var lastSavedMessage = ""
    @State private var plateSheetExercise: ExercisePlan?
    @State private var showVoiceLogSheet = false

    private var currentPlan: WorkoutDayPlan {
        store.plan(for: store.selectedDay)
    }

    private var accent: Color {
        Color(hex: currentPlan.accentHex)
    }

    private var navTitle: String {
        store.profile.name.isEmpty ? "TitanSplit" : "Hey, \(store.profile.name)"
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 16) {
                        dayStrip
                        heroCard

                        if currentPlan.isRestDay {
                            restDaySection
                        } else {
                            readinessBar
                            quickRestButtons

                            ForEach(currentPlan.exercises) { exercise in
                                ExerciseCardView(
                                    day: store.selectedDay,
                                    exercise: exercise,
                                    accent: accent,
                                    onOpenPlates: {
                                        plateSheetExercise = exercise
                                    }
                                )
                            }

                            sessionNotesCard
                            finishButton
                        }

                        Spacer(minLength: store.isRestTimerRunning ? 92 : 24)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
                .background(Color.primary.opacity(0.03))

                if store.isRestTimerRunning {
                    RestTimerBar()
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle(navTitle)
            .toolbar {
                if !currentPlan.isRestDay {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showVoiceLogSheet = true
                        } label: {
                            Label("Voice Log", systemImage: "waveform.and.mic")
                        }
                        .tint(.orange)
                    }
                }
            }
            .alert("Workout Saved", isPresented: $showSavedBanner) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(lastSavedMessage)
            }
            .sheet(isPresented: $showVoiceLogSheet) {
                VoiceLogSheet(day: store.selectedDay)
            }
            .sheet(item: $plateSheetExercise) { ex in
                let sets = store.sets(for: store.selectedDay, exercise: ex)
                let initial = ex.prTargetKg ?? sets.map(\.weightKg).max() ?? store.unit.barbellWeight
                PlateCalculatorSheet(day: store.selectedDay, exercise: ex, initialTarget: initial)
            }
            .animation(.spring(duration: 0.3), value: store.isRestTimerRunning)
        }
    }

    private var dayStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DayOfWeek.allCases) { day in
                    let isSelected = store.selectedDay == day
                    let isToday = DayOfWeek.today == day
                    let dayPlan = store.plan(for: day)

                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            store.selectedDay = day
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(day.shortName)
                                .font(.caption.bold())
                            Circle()
                                .fill(isSelected ? Color.white : (isToday ? Color(hex: dayPlan.accentHex) : Color.clear))
                                .frame(width: 6, height: 6)
                        }
                        .frame(width: 48, height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(isSelected ? Color(hex: dayPlan.accentHex) : Color.secondary.opacity(0.12))
                        )
                        .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var heroCard: some View {
        let stats = store.completionProgress(for: store.selectedDay)
        let volume = store.currentVolume(for: store.selectedDay)
        let progress = stats.total > 0 ? Double(stats.completed) / Double(stats.total) : 0

        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: currentPlan.systemImage)
                        .font(.subheadline.bold())
                    Text(currentPlan.day.fullName.uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(0.8)
                    if store.profile.progressiveOverloadEnabled && !currentPlan.isRestDay {
                        Text("AUTO-LOAD")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.white.opacity(0.22), in: Capsule())
                    }
                }
                .foregroundStyle(.white.opacity(0.9))

                Text(currentPlan.muscleGroup)
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                Text(currentPlan.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))

                if !currentPlan.isRestDay {
                    HStack(spacing: 14) {
                        Label("\(stats.completed)/\(stats.total) sets", systemImage: "checkmark.circle.fill")
                        Label("\(volume.cleanWeight) \(store.unit.label)", systemImage: "scalemass.fill")
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.top, 4)
                }
            }

            Spacer()

            if !currentPlan.isRestDay {
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.25), lineWidth: 7)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(.white, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.3), value: progress)
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                }
                .frame(width: 64, height: 64)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [accent, accent.opacity(0.75)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    // 5-Second Readiness Check -> PR Mode vs Back-Off Mode
    private var readinessBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("How do you feel today?")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(store.todayReadiness.modeLabel)
                    .font(.caption.bold())
                    .foregroundStyle(store.todayReadiness.tint)
            }

            HStack(spacing: 8) {
                ForEach(ReadinessLevel.allCases) { level in
                    let isSelected = store.todayReadiness == level
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            store.setReadiness(level, for: store.selectedDay)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: level.systemImage)
                                .font(.caption)
                            Text(level.title)
                                .font(.caption.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            isSelected ? level.tint : Color.secondary.opacity(0.1),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                        .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(store.todayReadiness.tint.opacity(0.25), lineWidth: 1)
        )
    }

    private var quickRestButtons: some View {
        HStack(spacing: 8) {
            Text("Quick Rest")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer()
            ForEach([60, 90, 120, 180], id: \.self) { secs in
                Button("\(secs)s") {
                    store.startRestTimer(seconds: secs)
                }
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.secondary.opacity(0.12), in: Capsule())
                .buttonStyle(.plain)
            }
        }
    }

    private var restDaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recovery Checklist")
                .font(.headline)

            ForEach(SplitTemplates.recoveryChecklist, id: \.self) { item in
                let checked = store.restDayChecklist.contains(item)
                Button {
                    store.toggleRestItem(item)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(checked ? accent : .secondary)
                        Text(item)
                            .font(.subheadline)
                            .foregroundStyle(checked ? .secondary : .primary)
                            .strikethrough(checked)
                        Spacer()
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var sessionNotesCard: some View {
        let binding = Binding<String>(
            get: { store.activeNotes[store.selectedDay] ?? "" },
            set: { store.activeNotes[store.selectedDay] = $0 }
        )
        return VStack(alignment: .leading, spacing: 8) {
            Text("Session Notes")
                .font(.subheadline.bold())
            TextField("Energy level, sleep, pain, or cues for next week...", text: binding, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.plain)
                .padding(12)
                .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var finishButton: some View {
        let stats = store.completionProgress(for: store.selectedDay)
        return Button {
            let result = store.saveSession(for: store.selectedDay)
            var lines: [String] = [
                "Logged \(result.session.completedSetCount) sets (\(result.session.totalVolumeKg.cleanWeight) \(store.unit.label) volume)."
            ]
            if !result.newPRs.isEmpty {
                let prNames = result.newPRs.map { "\($0.exerciseName) \($0.weightKg.cleanWeight) \(store.unit.label)" }.joined(separator: ", ")
                lines.append("\nNew PRs: \(prNames)")
            }
            if !result.progressedLifts.isEmpty {
                let bumps = result.progressedLifts.prefix(3).joined(separator: ", ")
                lines.append("\nNext week targets bumped: \(bumps)")
            }
            lastSavedMessage = lines.joined()
            showSavedBanner = true
        } label: {
            Label("Finish & Save Workout", systemImage: "flag.checkered")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(stats.completed > 0 ? accent : Color.secondary.opacity(0.35), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .foregroundStyle(.white)
        }
        .disabled(stats.completed == 0)
        .buttonStyle(.plain)
    }
}

struct ExerciseCardView: View {
    @Environment(WorkoutStore.self) private var store
    let day: DayOfWeek
    let exercise: ExercisePlan
    let accent: Color
    var onOpenPlates: () -> Void

    var body: some View {
        let sets = store.sets(for: day, exercise: exercise)
        let doneCount = sets.filter(\.isCompleted).count
        let step = store.unit.stepIncrement

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.name)
                        .font(.headline)
                    HStack(spacing: 8) {
                        Text(exercise.muscleTag)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(accent)
                        if let pr = exercise.prTargetKg {
                            Label("PR \(pr.cleanWeight) \(store.unit.label)", systemImage: "trophy.fill")
                                .font(.caption2.bold())
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.yellow.opacity(0.2), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                    }
                }
                Spacer()

                HStack(spacing: 8) {
                    Button(action: onOpenPlates) {
                        Image(systemName: "scalemass.fill")
                            .font(.caption)
                            .padding(7)
                            .background(Color.orange.opacity(0.14), in: Circle())
                            .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)

                    Text("\(doneCount)/\(sets.count)")
                        .font(.caption.monospacedDigit().bold())
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(doneCount == sets.count ? Color.green.opacity(0.2) : Color.secondary.opacity(0.12), in: Capsule())
                        .foregroundStyle(doneCount == sets.count ? .green : .secondary)
                }
            }

            if !exercise.notes.isEmpty {
                Text(exercise.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("SET")
                    .frame(width: 44, alignment: .leading)
                Text("WEIGHT (\(store.unit.label.uppercased()))")
                    .frame(maxWidth: .infinity, alignment: .center)
                Text("REPS")
                    .frame(width: 84, alignment: .center)
                Text("DONE")
                    .frame(width: 44, alignment: .trailing)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)

            ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                HStack(spacing: 8) {
                    Text(set.isWarmup ? "W\(index + 1)" : "\(index + 1)")
                        .font(.caption.bold())
                        .frame(width: 34, height: 28)
                        .background(set.isWarmup ? Color.blue.opacity(0.14) : Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(set.isWarmup ? .blue : .primary)

                    HStack(spacing: 4) {
                        Button {
                            store.updateSet(day: day, exercise: exercise, setIndex: index) {
                                $0.weightKg = max(0, $0.weightKg - step)
                            }
                        } label: {
                            Image(systemName: "minus")
                                .font(.caption2.bold())
                                .frame(width: 24, height: 28)
                        }
                        .buttonStyle(.plain)

                        Text(set.weightKg.cleanWeight)
                            .font(.subheadline.monospacedDigit().bold())
                            .frame(minWidth: 42)

                        Button {
                            store.updateSet(day: day, exercise: exercise, setIndex: index) {
                                $0.weightKg += step
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.caption2.bold())
                                .frame(width: 24, height: 28)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

                    HStack(spacing: 2) {
                        Button {
                            store.updateSet(day: day, exercise: exercise, setIndex: index) {
                                $0.reps = max(1, $0.reps - 1)
                            }
                        } label: {
                            Image(systemName: "minus")
                                .font(.caption2.bold())
                                .frame(width: 22, height: 28)
                        }
                        .buttonStyle(.plain)

                        Text("\(set.reps)")
                            .font(.subheadline.monospacedDigit().bold())
                            .frame(minWidth: 24)

                        Button {
                            store.updateSet(day: day, exercise: exercise, setIndex: index) {
                                $0.reps += 1
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.caption2.bold())
                                .frame(width: 22, height: 28)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(width: 84)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

                    Button {
                        store.updateSet(day: day, exercise: exercise, setIndex: index) {
                            $0.isCompleted.toggle()
                        }
                    } label: {
                        Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(set.isCompleted ? .green : .secondary)
                    }
                    .frame(width: 44, alignment: .trailing)
                    .buttonStyle(.plain)
                }
                .opacity(set.isCompleted ? 0.72 : 1.0)
            }

            HStack {
                Button {
                    store.addSet(day: day, exercise: exercise)
                } label: {
                    Label("Add Set", systemImage: "plus.circle")
                        .font(.caption.bold())
                }
                .buttonStyle(.plain)
                .foregroundStyle(accent)

                Spacer()

                if sets.count > 1 {
                    Button {
                        store.removeLastSet(day: day, exercise: exercise)
                    } label: {
                        Label("Remove", systemImage: "minus.circle")
                            .font(.caption.bold())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 2)
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.secondary.opacity(0.14), lineWidth: 1)
        )
    }
}
