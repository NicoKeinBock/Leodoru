import Foundation

/// Keeps track of finished pomodoros, points and unlocked achievements,
/// and saves them in UserDefaults so they survive an app restart.
@Observable
final class ProgressStore {
    static let pointsPerPomodoro = 10

    private enum Key {
        static let completedPomodoros = "progress.completedPomodoros"
        static let completedSessions = "progress.completedSessions"
        static let unlockedAchievementIDs = "progress.unlockedAchievementIDs"
    }

    @ObservationIgnored private let defaults: UserDefaults
    let achievements: [Achievement]

    private(set) var completedPomodoros: Int {
        didSet { defaults.set(completedPomodoros, forKey: Key.completedPomodoros) }
    }

    private(set) var completedSessions: Int {
        didSet { defaults.set(completedSessions, forKey: Key.completedSessions) }
    }

    private(set) var unlockedAchievementIDs: Set<Int> {
        didSet { defaults.set(Array(unlockedAchievementIDs), forKey: Key.unlockedAchievementIDs) }
    }

    init(defaults: UserDefaults = .standard, achievements: [Achievement] = Leodoro.achievements) {
        self.defaults = defaults
        self.achievements = achievements
        completedPomodoros = defaults.integer(forKey: Key.completedPomodoros)
        completedSessions = defaults.integer(forKey: Key.completedSessions)
        unlockedAchievementIDs = Set(defaults.array(forKey: Key.unlockedAchievementIDs) as? [Int] ?? [])
    }

    /// Points for every finished pomodoro plus the bonus of every unlocked achievement.
    var points: Int {
        let bonus = achievements
            .filter { unlockedAchievementIDs.contains($0.id) }
            .reduce(0) { $0 + $1.points }
        return completedPomodoros * Self.pointsPerPomodoro + bonus
    }

    func isUnlocked(_ achievement: Achievement) -> Bool {
        unlockedAchievementIDs.contains(achievement.id)
    }

    /// Counts a finished pomodoro and returns the achievements it unlocked.
    @discardableResult
    func recordFinishedPomodoro() -> [Achievement] {
        completedPomodoros += 1
        let newlyUnlocked = achievements.filter {
            !isUnlocked($0) && completedPomodoros >= $0.requiredPomodoros
        }
        if !newlyUnlocked.isEmpty {
            unlockedAchievementIDs.formUnion(newlyUnlocked.map(\.id))
        }
        return newlyUnlocked
    }

    func recordFinishedSession() {
        completedSessions += 1
    }
}
