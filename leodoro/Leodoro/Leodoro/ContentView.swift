// xcode: set sdk=iOS

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }
            AchievementList()
                .tabItem {
                    Label("Achievements", systemImage: "star")
                }
            InfoView()
                .tabItem {
                    Label("Info", systemImage: "info")
                }
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}

#Preview {
    ContentView()
        .environment(ProgressStore())
}
