import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayWorkoutView()
                .tabItem {
                    Label("Today", systemImage: "figure.strengthtraining.traditional")
                }
                .tag(0)

            SplitOverviewView { _ in
                selectedTab = 0
            }
            .tabItem {
                Label("Split", systemImage: "calendar")
            }
            .tag(1)

            ProgressTrackerView()
                .tabItem {
                    Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(2)
        }
        .tint(.orange)
    }
}

#Preview {
    ContentView()
        .environment(WorkoutStore())
}
