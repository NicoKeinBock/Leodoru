import Foundation

struct Achievement: Hashable, Codable, Identifiable {
    var id: Int
    var title: String
    var description: String
    var points: Int
    var imageName: String
    /// Number of finished pomodoros (over all sessions) needed to unlock this achievement.
    var requiredPomodoros: Int
}
