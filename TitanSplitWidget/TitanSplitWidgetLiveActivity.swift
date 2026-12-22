#if canImport(ActivityKit) && canImport(WidgetKit) && os(iOS)
import ActivityKit
import SwiftUI
import WidgetKit

struct RestTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            // Lock Screen / Notification Banner Presentation
            lockScreenView(context: context)
                .activityBackgroundTint(Color(red: 0.08, green: 0.09, blue: 0.12))
                .activitySystemActionForegroundColor(.orange)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Dynamic Island
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("REST", systemImage: "timer")
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                        Text(context.state.exerciseName)
                            .font(.caption.bold())
                            .lineLimit(1)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: timerRange(endDate: context.state.endDate), countsDown: true)
                        .font(.title2.monospacedDigit().bold())
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.trailing)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("NEXT: SET \(context.state.nextSetNumber)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                            if context.state.nextReps > 0 {
                                Text("\(context.state.nextWeightText) × \(context.state.nextReps)")
                                    .font(.subheadline.monospacedDigit().bold())
                            } else {
                                Text(context.state.nextWeightText)
                                    .font(.subheadline.bold())
                            }
                        }

                        Spacer()

                        if !context.state.platesSummary.isEmpty {
                            HStack(spacing: 4) {
                                Image(systemName: "scalemass.fill")
                                    .font(.caption2)
                                Text(context.state.platesSummary)
                                    .font(.caption.monospacedDigit().bold())
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.22), in: Capsule())
                            .foregroundStyle(.orange)
                        }
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    Text(context.state.nextWeightText)
                        .font(.caption2.monospacedDigit().bold())
                        .lineLimit(1)
                }
            } compactTrailing: {
                Text(timerInterval: timerRange(endDate: context.state.endDate), countsDown: true)
                    .font(.caption2.monospacedDigit().bold())
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 44)
            } minimal: {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
            }
            .keylineTint(.orange)
        }
    }

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<RestTimerAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                    Text("TitanSplit • \(context.attributes.workoutTitle)")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.8))
                }
                Spacer()
                Text(timerInterval: timerRange(endDate: context.state.endDate), countsDown: true)
                    .font(.title2.monospacedDigit().bold())
                    .foregroundStyle(.orange)
            }

            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next: \(context.state.exerciseName) • Set \(context.state.nextSetNumber)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    if context.state.nextReps > 0 {
                        Text("\(context.state.nextWeightText) × \(context.state.nextReps) reps")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.78))
                    }
                }

                Spacer()

                if !context.state.platesSummary.isEmpty {
                    Text(context.state.platesSummary)
                        .font(.caption.monospacedDigit().bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.orange.opacity(0.24), in: Capsule())
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(16)
    }

    private func timerRange(endDate: Date) -> ClosedRange<Date> {
        let now = Date()
        return now...max(now, endDate)
    }
}
#endif
