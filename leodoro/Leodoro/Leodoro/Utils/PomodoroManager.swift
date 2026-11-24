import Foundation

struct PomodoroManager {

    enum PomodoroState {
        case NotStarted
        case Work
        case Pause
        case Rest
    }

    /// Durations in seconds (kept short for testing; use 25 * 60 / 5 * 60 for real sessions).
    let workDuration: Int
    let pauseDuration: Int
    let rounds: Int

    private let sequence: [PomodoroState]
    private var currentIndex = 0

    private(set) var pomodoroFinished = 0

    init(workDuration: Int = 10, pauseDuration: Int = 4, rounds: Int = 4) {
        self.workDuration = workDuration
        self.pauseDuration = pauseDuration
        self.rounds = max(1, rounds)

        // NotStarted, then Work/Pause pairs, with the last Pause replaced by a long Rest.
        var sequence: [PomodoroState] = [.NotStarted]
        for round in 1...self.rounds {
            sequence.append(.Work)
            sequence.append(round == self.rounds ? .Rest : .Pause)
        }
        self.sequence = sequence
    }

    var state: PomodoroState {
        sequence[currentIndex]
    }

    var isFinished: Bool {
        state == .Rest
    }

    mutating func startSession() {
        currentIndex = 1
        pomodoroFinished = 0
    }

    @discardableResult
    mutating func next() -> PomodoroState {
        guard currentIndex < sequence.count - 1 else { return state }

        if state == .Work {
            pomodoroFinished += 1
        }
        currentIndex += 1
        return state
    }

    func isWorking() -> Bool {
        state == .Work
    }

    func time() -> Int {
        switch state {
            case .NotStarted, .Rest: 0
            case .Pause: pauseDuration
            case .Work: workDuration
        }
    }

    func info() -> String {
        switch state {
            case .NotStarted: "Let's start."
            case .Pause: "Well done. Take a short 5 minute break."
            case .Work: "Let's be productive. Stay focused for 25 minutes."
            case .Rest: "Awesome! You finished \(pomodoroFinished) pomodoros. Time for a well deserved 25-30 minute rest."
        }
    }

    func imageName() -> String {
        switch state {
            case .NotStarted, .Work: "PomodoroClock"
            case .Pause: "PomodoroCafe"
            case .Rest: "PomodoroShake"
        }
    }
}
