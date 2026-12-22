import Foundation

#if canImport(ActivityKit) && os(iOS)
import ActivityKit

struct RestTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Exact timestamp when the rest timer finishes (drives native Lock Screen & Dynamic Island countdown)
        var endDate: Date
        var totalSeconds: Int
        var exerciseName: String
        var nextSetNumber: Int
        var nextWeightText: String
        var nextReps: Int
        /// Pre-formatted plates per side, e.g. "3×20/side" or "2×20 + 1×5/side"
        var platesSummary: String
    }

    var workoutTitle: String
}
#endif
