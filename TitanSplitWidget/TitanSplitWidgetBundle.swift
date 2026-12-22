import SwiftUI
import WidgetKit

@main
struct TitanSplitWidgetBundle: WidgetBundle {
    var body: some Widget {
        #if canImport(ActivityKit) && os(iOS)
        RestTimerLiveActivity()
        #endif
    }
}
