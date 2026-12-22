#if canImport(WidgetKit) && os(iOS)
import SwiftUI
import WidgetKit

@main
struct TitanSplitWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivity()
    }
}
#endif
