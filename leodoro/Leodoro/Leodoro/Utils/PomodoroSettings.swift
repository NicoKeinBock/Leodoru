import Foundation

/// The user's timer settings, stored in UserDefaults (SettingsView edits them via @AppStorage).
struct PomodoroSettings: Equatable {
    enum Key {
        static let workMinutes = "settings.workMinutes"
        static let breakMinutes = "settings.breakMinutes"
        static let rounds = "settings.rounds"
        static let demoMode = "settings.demoMode"
    }

    static let defaultWorkMinutes = 25
    static let defaultBreakMinutes = 5
    static let defaultRounds = 4

    var workMinutes = defaultWorkMinutes
    var breakMinutes = defaultBreakMinutes
    var rounds = defaultRounds
    /// Counts the durations in seconds instead of minutes, for testing and demos.
    var demoMode = false

    static func load(from defaults: UserDefaults = .standard) -> PomodoroSettings {
        PomodoroSettings(
            workMinutes: defaults.object(forKey: Key.workMinutes) as? Int ?? defaultWorkMinutes,
            breakMinutes: defaults.object(forKey: Key.breakMinutes) as? Int ?? defaultBreakMinutes,
            rounds: defaults.object(forKey: Key.rounds) as? Int ?? defaultRounds,
            demoMode: defaults.bool(forKey: Key.demoMode)
        )
    }

    func makeManager() -> PomodoroManager {
        let unit = demoMode ? 1 : 60
        return PomodoroManager(workDuration: workMinutes * unit,
                               pauseDuration: breakMinutes * unit,
                               rounds: rounds)
    }
}
