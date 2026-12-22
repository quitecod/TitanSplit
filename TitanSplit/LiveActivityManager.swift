import Foundation

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

struct NextSetPreview: Hashable, Sendable {
    let exerciseName: String
    let setNumber: Int
    let weightText: String
    let reps: Int
    let platesSummary: String
}

@MainActor
final class LiveActivityManager {
    static let shared = LiveActivityManager()

    #if canImport(ActivityKit) && os(iOS)
    private var currentActivity: Activity<RestTimerAttributes>?
    #endif

    private init() {}

    func startOrUpdate(
        workoutTitle: String,
        seconds: Int,
        nextSet: NextSetPreview?
    ) {
        #if canImport(ActivityKit) && os(iOS)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let endDate = Date().addingTimeInterval(TimeInterval(max(1, seconds)))
        let state = RestTimerAttributes.ContentState(
            endDate: endDate,
            totalSeconds: max(1, seconds),
            exerciseName: nextSet?.exerciseName ?? workoutTitle,
            nextSetNumber: nextSet?.setNumber ?? 1,
            nextWeightText: nextSet?.weightText ?? "Ready",
            nextReps: nextSet?.reps ?? 0,
            platesSummary: nextSet?.platesSummary ?? ""
        )

        let content = ActivityContent(state: state, staleDate: endDate.addingTimeInterval(30))

        if let existing = currentActivity {
            Task {
                await existing.update(content)
            }
        } else {
            let attributes = RestTimerAttributes(workoutTitle: workoutTitle)
            do {
                currentActivity = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
            } catch {
                // Fails gracefully if Widget Extension target hasn't been attached yet
            }
        }
        #endif
    }

    func end() {
        #if canImport(ActivityKit) && os(iOS)
        guard let existing = currentActivity else { return }
        currentActivity = nil
        Task {
            await existing.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
