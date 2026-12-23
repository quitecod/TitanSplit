import SwiftUI

struct ContentView: View {
    @Environment(WorkoutStore.self) private var store
    @State private var selectedTab: Int = 0

    var body: some View {
        Group {
            if !store.isAuthenticatedOrGuest {
                AuthView()
            } else if !store.profile.hasCompletedOnboarding {
                OnboardingView()
            } else {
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

                    BadgesView()
                        .tabItem {
                            Label("Badges", systemImage: "medal.fill")
                        }
                        .tag(3)
                }
                .tint(.orange)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: store.isAuthenticatedOrGuest)
        .animation(.easeInOut(duration: 0.25), value: store.profile.hasCompletedOnboarding)
    }
}

#Preview {
    ContentView()
        .environment(WorkoutStore.shared)
}
