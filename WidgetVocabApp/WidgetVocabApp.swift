import SwiftUI

@main
struct WidgetVocabApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onOpenURL { url in
                    appState.handleDeepLink(url)
                }
                .sheet(item: $appState.deepLinkedWord) { word in
                    WordDetailSheet(word: word)
                        .environmentObject(appState)
                }
        }
    }
}
