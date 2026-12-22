
import Foundation
import SwiftUI

@Observable
class PomodoroViewModel {
    var pomodoroManager: PomodoroManager

    var progress: Double
    var progressColor: Color
    var image: String
    var info: String
    var timeLeft: String
    var isProgressVisible: Bool
    var isPaused: Bool
    /// Achievements unlocked during this session, shown in the view.
    var unlockedAchievements: [Achievement] = []

    /// When the current phase started (shifted forward by the time spent paused).
    var startDate: Date

    @ObservationIgnored private let progressStore: ProgressStore?
    @ObservationIgnored private let notifier: PhaseNotifying?
    @ObservationIgnored private let sessionStorage: SessionStorage?
    @ObservationIgnored private var timer: Timer?
    /// Seconds already elapsed in the current phase when the timer was paused.
    @ObservationIgnored private var elapsedBeforePause: TimeInterval = 0

    init(pomodoroManager: PomodoroManager,
         progressStore: ProgressStore? = nil,
         notifier: PhaseNotifying? = nil,
         sessionStorage: SessionStorage? = nil) {
        isProgressVisible = true
        isPaused = false

        timeLeft = ""
        progress = 0

        progressColor = .pomodoroRed
        image = ""
        info = ""

        startDate = Date.now

        self.pomodoroManager = pomodoroManager
        self.progressStore = progressStore
        self.notifier = notifier
        self.sessionStorage = sessionStorage
    }

    var isRunning: Bool {
        pomodoroManager.state == .Work || pomodoroManager.state == .Pause
    }

    func startPomodoroSession(now: Date = .now) {
        startDate = now
        isPaused = false
        isProgressVisible = true
        progress = 0
        unlockedAchievements = []
        pomodoroManager.startSession()
        timeLeft = formatTime(time: pomodoroManager.time())
        updateView()

        notifier?.requestAuthorization()
        scheduleNotifications(now: now)
        saveSession()
        startTimer()
    }

    /// Continues the session saved before the app was closed, if there is one; otherwise starts a new one.
    func restoreOrStartSession(now: Date = .now) {
        if !restoreSavedSession(now: now) {
            startPomodoroSession(now: now)
        }
    }

    /// Restores the saved session and catches up on the time that passed since. Returns false if there is none.
    @discardableResult
    func restoreSavedSession(now: Date = .now) -> Bool {
        guard let saved = sessionStorage?.load() else { return false }
        guard saved.manager.state == .Work || saved.manager.state == .Pause else {
            sessionStorage?.clear()
            return false
        }

        pomodoroManager = saved.manager
        startDate = saved.startDate
        isPaused = saved.isPaused
        elapsedBeforePause = saved.elapsedBeforePause
        isProgressVisible = true
        unlockedAchievements = []
        updateView()

        if isPaused {
            showProgress(elapsedTime: Int(elapsedBeforePause))
        } else {
            tick(now: now)
            if isRunning {
                scheduleNotifications(now: now)
                startTimer()
            }
        }
        return true
    }

    func pause(now: Date = .now) {
        guard !isPaused, isRunning else { return }
        elapsedBeforePause = now.timeIntervalSince(startDate)
        timer?.invalidate()
        timer = nil
        notifier?.cancelAll()
        isPaused = true
        saveSession()
    }

    func resume(now: Date = .now) {
        guard isPaused else { return }
        // Shift the start date so the time spent paused is not counted.
        startDate = now - elapsedBeforePause
        isPaused = false
        scheduleNotifications(now: now)
        saveSession()
        startTimer()
    }

    func togglePause() {
        isPaused ? resume() : pause()
    }

    /// Ends the session: stops the timer, cancels its notifications and forgets the saved session.
    func stop() {
        stopTimer()
        notifier?.cancelAll()
        sessionStorage?.clear()
    }

    /// Only stops the ticking (e.g. when the view goes away); the session itself keeps going.
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func saveSession() {
        guard isRunning else { return }
        sessionStorage?.save(SavedSession(manager: pomodoroManager,
                                          startDate: startDate,
                                          isPaused: isPaused,
                                          elapsedBeforePause: elapsedBeforePause))
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            self?.tick(now: timer.fireDate)
        }
    }

    func tick(now: Date = .now) {
        guard isRunning, !isPaused else { return }

        var elapsedTime = Int(now.timeIntervalSince(startDate))

        // Catch up on every phase that ended since the last tick
        // (more than one if the app was in the background).
        while isRunning && elapsedTime > pomodoroManager.time() {
            startDate += TimeInterval(pomodoroManager.time())
            advancePhase()
            elapsedTime = Int(now.timeIntervalSince(startDate))
        }

        guard isRunning else { return }
        showProgress(elapsedTime: elapsedTime)
    }

    private func showProgress(elapsedTime: Int) {
        let duration = pomodoroManager.time()
        progress = duration == 0 ? 1 : min(1, Double(elapsedTime) / Double(duration))
        timeLeft = formatTime(time: duration - elapsedTime)
    }

    private func advancePhase() {
        if pomodoroManager.isWorking(), let progressStore {
            unlockedAchievements += progressStore.recordFinishedPomodoro()
        }

        let state = pomodoroManager.next()
        progress = 0
        timeLeft = formatTime(time: pomodoroManager.time())

        if state == .Rest {
            stop()
            isProgressVisible = false
            progressStore?.recordFinishedSession()
        } else {
            saveSession()
        }

        updateView()
    }

    /// Schedules one notification for the end of the current phase and of every phase after it,
    /// so the user is told even while the app is in the background.
    private func scheduleNotifications(now: Date) {
        guard let notifier else { return }
        notifier.cancelAll()

        let phases = pomodoroManager.remainingPhases
        var secondsUntilEnd = -now.timeIntervalSince(startDate)

        for (index, (phase, nextPhase)) in zip(phases, phases.dropFirst()).enumerated() {
            secondsUntilEnd += TimeInterval(pomodoroManager.duration(of: phase))
            guard secondsUntilEnd > 0 else { continue }
            let (title, body) = notificationText(after: phase, next: nextPhase)
            notifier.schedule(id: "leodoro.phase.\(index)", after: secondsUntilEnd, title: title, body: body)
        }
    }

    func notificationText(after phase: PomodoroManager.PomodoroState,
                          next: PomodoroManager.PomodoroState) -> (title: String, body: String) {
        switch (phase, next) {
            case (.Work, .Rest):
                ("Session complete!", "You finished all \(pomodoroManager.rounds) pomodoros. Time for a longer rest.")
            case (.Work, _):
                ("Pomodoro done 🍅", "Well done. Take a short break.")
            default:
                ("Break is over", "Time to focus again.")
        }
    }

    func formatTime(time: Int) -> String {
        if time==0 {
            return "Well Done!"
        } else if time<60 {
            return "\(time) sec"
        }
        let sec = time%60 == 0 ? "" : "\(time%60) sec"
        return "\(time/60) min \(sec)"
    }

    func updateView() {
        self.progressColor = self.pomodoroManager.isWorking() ? .pomodoroRed : .pomodoroGreen
        self.image = self.pomodoroManager.imageName()
        self.info = self.pomodoroManager.info()

    }
}
