import SwiftUI

struct SettingsView: View {
    typealias Key = PomodoroSettings.Key

    @AppStorage(Key.workMinutes) private var workMinutes = PomodoroSettings.defaultWorkMinutes
    @AppStorage(Key.breakMinutes) private var breakMinutes = PomodoroSettings.defaultBreakMinutes
    @AppStorage(Key.rounds) private var rounds = PomodoroSettings.defaultRounds
    @AppStorage(Key.demoMode) private var demoMode = false

    private var unit: String { demoMode ? "sec" : "min" }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper("Focus: \(workMinutes) \(unit)", value: $workMinutes, in: 1...90)
                    Stepper("Short break: \(breakMinutes) \(unit)", value: $breakMinutes, in: 1...30)
                    Stepper("Pomodoros per session: \(rounds)", value: $rounds, in: 1...8)
                } header: {
                    Text("Session")
                } footer: {
                    Text("Changes apply to the next session you start.")
                }

                Section {
                    Toggle("Demo mode", isOn: $demoMode)
                } footer: {
                    Text("Counts the durations in seconds instead of minutes, so you can try a whole session quickly.")
                }

                Section {
                    Button("Reset to Defaults") {
                        workMinutes = PomodoroSettings.defaultWorkMinutes
                        breakMinutes = PomodoroSettings.defaultBreakMinutes
                        rounds = PomodoroSettings.defaultRounds
                        demoMode = false
                    }
                }
            }
            .tint(.pomodoroRed)
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
}
