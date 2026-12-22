import Foundation

/// Everything needed to continue a running session after the app was closed.
struct SavedSession: Codable {
    var manager: PomodoroManager
    var startDate: Date
    var isPaused: Bool
    var elapsedBeforePause: TimeInterval
}

/// Saves the running session in UserDefaults.
struct SessionStorage {
    private static let key = "session.running"
    var defaults: UserDefaults = .standard

    func save(_ session: SavedSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        defaults.set(data, forKey: Self.key)
    }

    func load() -> SavedSession? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        return try? JSONDecoder().decode(SavedSession.self, from: data)
    }

    func clear() {
        defaults.removeObject(forKey: Self.key)
    }
}
