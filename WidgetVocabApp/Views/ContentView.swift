import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayView()
                .tabItem {
                    Label("今日字卡", systemImage: "rectangle.stack.fill")
                }
                .tag(0)

            PlanACommuteView()
                .tabItem {
                    Label("通勤實戰", systemImage: "car.fill")
                }
                .tag(1)

            PracticeHubView()
                .tabItem {
                    Label("全方位練", systemImage: "mic.badge.plus")
                }
                .tag(2)

            LibraryView()
                .tabItem {
                    Label("單字庫", systemImage: "books.vertical.fill")
                }
                .tag(3)

            StatsView()
                .tabItem {
                    Label("進度", systemImage: "chart.bar.fill")
                }
                .tag(4)
        }
        .tint(Color(hex: "#B45309"))
    }
}
