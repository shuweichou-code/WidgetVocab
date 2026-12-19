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

            PracticeHubView()
                .tabItem {
                    Label("測驗發音", systemImage: "mic.badge.plus")
                }
                .tag(1)

            LibraryView()
                .tabItem {
                    Label("單字庫", systemImage: "books.vertical.fill")
                }
                .tag(2)

            WidgetStudioView()
                .tabItem {
                    Label("小工具", systemImage: "rectangle.3.group.fill")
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
