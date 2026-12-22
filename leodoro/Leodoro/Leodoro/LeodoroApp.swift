import SwiftUI

@main
struct LeodoroApp: App {
    @State private var progressStore = ProgressStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(progressStore)
        }
    }
}
