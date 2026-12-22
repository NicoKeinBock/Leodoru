import Foundation

struct PomodoroManager: Codable {

    enum PomodoroState: String, Codable {
        case NotStarted
        case Work
        case Pause
        case Rest
    }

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

    /// The phases from the current one up to and including the final rest.
    var remainingPhases: [PomodoroState] {
        Array(sequence[currentIndex...])
    }

    func duration(of state: PomodoroState) -> Int {
        switch state {
            case .NotStarted, .Rest: 0
            case .Pause: pauseDuration
            case .Work: workDuration
        }
    }

    func time() -> Int {
        duration(of: state)
    }

    func info() -> String {
        switch state {
            case .NotStarted: "Let's start."
            case .Pause: "Well done. Take a short break of \(Self.describe(pauseDuration))."
            case .Work: "Let's be productive. Stay focused for \(Self.describe(workDuration))."
            case .Rest: "Awesome! You finished \(pomodoroFinished) pomodoros. Time for a well deserved 25-30 minute rest."
        }
    }

    /// "25 minutes", "1 minute", "10 seconds", ...
    static func describe(_ seconds: Int) -> String {
        if seconds >= 60 && seconds % 60 == 0 {
            let minutes = seconds / 60
            return minutes == 1 ? "1 minute" : "\(minutes) minutes"
        }
        return seconds == 1 ? "1 second" : "\(seconds) seconds"
    }

    func imageName() -> String {
        switch state {
            case .NotStarted, .Work: "PomodoroClock"
            case .Pause: "PomodoroCafe"
            case .Rest: "PomodoroShake"
        }
    }
}
