import Foundation
import Testing
@testable import Leodoro

// MARK: - Helpers

private func makeDefaults() -> UserDefaults {
    UserDefaults(suiteName: "LeodoroTests.\(UUID().uuidString)")!
}

private let testAchievements = [
    Achievement(id: 1, title: "First", description: "", points: 100, imageName: "", requiredPomodoros: 1),
    Achievement(id: 2, title: "Four", description: "", points: 50, imageName: "", requiredPomodoros: 4),
]

private final class FakeNotifier: PhaseNotifying {
    struct Scheduled: Equatable {
        let id: String
        let seconds: TimeInterval
        let title: String
    }

    var authorizationRequested = false
    var scheduled: [Scheduled] = []
    var cancelCount = 0

    func requestAuthorization() { authorizationRequested = true }

    func schedule(id: String, after seconds: TimeInterval, title: String, body: String) {
        scheduled.append(Scheduled(id: id, seconds: seconds, title: title))
    }

    func cancelAll() {
        cancelCount += 1
        scheduled = []
    }
}

// MARK: - PomodoroManager

struct PomodoroManagerTests {

    @Test func infoTextUsesTheConfiguredDurations() {
        var manager = PomodoroManager(workDuration: 50 * 60, pauseDuration: 60, rounds: 2)
        manager.startSession()
        #expect(manager.info() == "Let's be productive. Stay focused for 50 minutes.")
        manager.next()
        #expect(manager.info() == "Well done. Take a short break of 1 minute.")
        #expect(PomodoroManager.describe(10) == "10 seconds")
    }

    @Test func sequenceAlternatesWorkAndPauseAndEndsWithRest() {
        var manager = PomodoroManager(workDuration: 10, pauseDuration: 4, rounds: 2)
        #expect(manager.state == .NotStarted)

        manager.startSession()
        #expect(manager.state == .Work)
        #expect(manager.next() == .Pause)
        #expect(manager.next() == .Work)
        #expect(manager.next() == .Rest)
        #expect(manager.isFinished)
        #expect(manager.pomodoroFinished == 2)

        // Calling next() after the end keeps the state.
        #expect(manager.next() == .Rest)
        #expect(manager.pomodoroFinished == 2)
    }

    @Test func remainingPhasesAndDurations() {
        var manager = PomodoroManager(workDuration: 10, pauseDuration: 4, rounds: 2)
        manager.startSession()
        #expect(manager.remainingPhases == [.Work, .Pause, .Work, .Rest])
        #expect(manager.duration(of: .Work) == 10)
        #expect(manager.duration(of: .Pause) == 4)
        #expect(manager.duration(of: .Rest) == 0)
    }
}

// MARK: - ProgressStore

struct ProgressStoreTests {

    @Test func unlocksAchievementsAndCountsPoints() {
        let store = ProgressStore(defaults: makeDefaults(), achievements: testAchievements)
        #expect(store.points == 0)

        let first = store.recordFinishedPomodoro()
        #expect(first.map(\.id) == [1])
        #expect(store.points == 1 * ProgressStore.pointsPerPomodoro + 100)

        store.recordFinishedPomodoro()
        store.recordFinishedPomodoro()
        let fourth = store.recordFinishedPomodoro()
        #expect(fourth.map(\.id) == [2])
        #expect(store.points == 4 * ProgressStore.pointsPerPomodoro + 150)

        // Already unlocked achievements are not reported again.
        #expect(store.recordFinishedPomodoro().isEmpty)
    }

    @Test func progressSurvivesRestart() {
        let defaults = makeDefaults()
        let store = ProgressStore(defaults: defaults, achievements: testAchievements)
        store.recordFinishedPomodoro()
        store.recordFinishedSession()

        let reloaded = ProgressStore(defaults: defaults, achievements: testAchievements)
        #expect(reloaded.completedPomodoros == 1)
        #expect(reloaded.completedSessions == 1)
        #expect(reloaded.isUnlocked(testAchievements[0]))
        #expect(!reloaded.isUnlocked(testAchievements[1]))
        #expect(reloaded.points == store.points)
    }

    @Test func bundledAchievementDataLoads() {
        #expect(!achievements.isEmpty)
        #expect(achievements.allSatisfy { $0.requiredPomodoros > 0 })
    }
}

// MARK: - PomodoroViewModel

@MainActor
struct PomodoroViewModelTests {
    let start = Date(timeIntervalSinceReferenceDate: 0)

    private func makeViewModel(rounds: Int = 2,
                               store: ProgressStore? = nil,
                               sessionStorage: SessionStorage? = nil) -> (PomodoroViewModel, ProgressStore, FakeNotifier) {
        let store = store ?? ProgressStore(defaults: makeDefaults(), achievements: testAchievements)
        let notifier = FakeNotifier()
        let viewModel = PomodoroViewModel(
            pomodoroManager: PomodoroManager(workDuration: 10, pauseDuration: 4, rounds: rounds),
            progressStore: store,
            notifier: notifier,
            sessionStorage: sessionStorage
        )
        return (viewModel, store, notifier)
    }

    @Test func formatTime() {
        let (viewModel, _, _) = makeViewModel()
        #expect(viewModel.formatTime(time: 0) == "Well Done!")
        #expect(viewModel.formatTime(time: 42) == "42 sec")
        #expect(viewModel.formatTime(time: 120) == "2 min ")
        #expect(viewModel.formatTime(time: 125) == "2 min 5 sec")
    }

    @Test func tickUpdatesProgressAndTimeLeft() {
        let (viewModel, _, _) = makeViewModel()
        viewModel.startPomodoroSession(now: start)
        defer { viewModel.stop() }

        viewModel.tick(now: start + 5)
        #expect(viewModel.pomodoroManager.state == .Work)
        #expect(viewModel.progress == 0.5)
        #expect(viewModel.timeLeft == "5 sec")
    }

    @Test func finishingWorkRecordsPomodoroAndUnlocksAchievement() {
        let (viewModel, store, _) = makeViewModel()
        viewModel.startPomodoroSession(now: start)
        defer { viewModel.stop() }

        viewModel.tick(now: start + 11)
        #expect(viewModel.pomodoroManager.state == .Pause)
        #expect(store.completedPomodoros == 1)
        #expect(viewModel.unlockedAchievements.map(\.id) == [1])
        #expect(viewModel.timeLeft == "3 sec")
    }

    @Test func catchesUpOnAllPhasesAfterBackground() {
        let (viewModel, store, _) = makeViewModel(rounds: 2)
        viewModel.startPomodoroSession(now: start)

        // Work 10 + Pause 4 + Work 10 = 24 seconds for the whole session.
        viewModel.tick(now: start + 60)
        #expect(viewModel.pomodoroManager.state == .Rest)
        #expect(!viewModel.isProgressVisible)
        #expect(store.completedPomodoros == 2)
        #expect(store.completedSessions == 1)
    }

    @Test func pauseFreezesTheTimer() {
        let (viewModel, store, _) = makeViewModel()
        viewModel.startPomodoroSession(now: start)
        defer { viewModel.stop() }

        viewModel.pause(now: start + 5)
        #expect(viewModel.isPaused)

        // Ticks while paused change nothing.
        viewModel.tick(now: start + 100)
        #expect(viewModel.pomodoroManager.state == .Work)

        // After a 100 s pause, 5 s of work are still left.
        viewModel.resume(now: start + 105)
        viewModel.tick(now: start + 108)
        #expect(viewModel.pomodoroManager.state == .Work)
        #expect(viewModel.timeLeft == "2 sec")
        #expect(store.completedPomodoros == 0)
    }

    @Test func schedulesNotificationsForEveryPhaseEnd() {
        let (viewModel, _, notifier) = makeViewModel(rounds: 2)
        viewModel.startPomodoroSession(now: start)
        defer { viewModel.stop() }

        #expect(notifier.authorizationRequested)
        #expect(notifier.scheduled.map(\.seconds) == [10, 14, 24])
        #expect(notifier.scheduled.last?.title == "Session complete!")
    }

    @Test func pauseCancelsAndResumeReschedulesNotifications() {
        let (viewModel, _, notifier) = makeViewModel(rounds: 2)
        viewModel.startPomodoroSession(now: start)
        defer { viewModel.stop() }

        viewModel.pause(now: start + 5)
        #expect(notifier.scheduled.isEmpty)

        viewModel.resume(now: start + 50)
        #expect(notifier.scheduled.map(\.seconds) == [5, 9, 19])
    }

    // MARK: Safe stop & keeping a session alive

    @Test func stopForgetsTheSavedSession() {
        let storage = SessionStorage(defaults: makeDefaults())
        let (viewModel, _, notifier) = makeViewModel(sessionStorage: storage)
        viewModel.startPomodoroSession(now: start)
        #expect(storage.load() != nil)

        viewModel.stop()
        #expect(storage.load() == nil)
        #expect(notifier.scheduled.isEmpty)
    }

    @Test func stopTimerKeepsTheSavedSession() {
        let storage = SessionStorage(defaults: makeDefaults())
        let (viewModel, _, _) = makeViewModel(sessionStorage: storage)
        viewModel.startPomodoroSession(now: start)
        viewModel.stopTimer()
        #expect(storage.load() != nil)
        storage.clear()
    }

    @Test func finishedSessionIsNotSaved() {
        let storage = SessionStorage(defaults: makeDefaults())
        let (viewModel, _, _) = makeViewModel(sessionStorage: storage)
        viewModel.startPomodoroSession(now: start)
        viewModel.tick(now: start + 60)
        #expect(viewModel.pomodoroManager.state == .Rest)
        #expect(storage.load() == nil)
    }

    @Test func restoresSessionAfterAppWasClosed() {
        let defaults = makeDefaults()
        let storage = SessionStorage(defaults: defaults)
        let store = ProgressStore(defaults: defaults, achievements: testAchievements)

        // First app launch: start a session, then the app gets killed.
        let (first, _, _) = makeViewModel(store: store, sessionStorage: storage)
        first.startPomodoroSession(now: start)
        first.stopTimer()

        // Second launch 12 seconds later: the first pomodoro (10 s) is over, we're 2 s into the break.
        let (second, _, notifier) = makeViewModel(store: store, sessionStorage: storage)
        second.restoreOrStartSession(now: start + 12)
        defer { second.stop() }

        #expect(second.pomodoroManager.state == .Pause)
        #expect(second.timeLeft == "2 sec")
        #expect(store.completedPomodoros == 1)
        #expect(second.unlockedAchievements.map(\.id) == [1])
        #expect(notifier.scheduled.map(\.seconds) == [2, 12])
    }

    @Test func restoresPausedSessionStillPaused() {
        let storage = SessionStorage(defaults: makeDefaults())
        let (first, _, _) = makeViewModel(sessionStorage: storage)
        first.startPomodoroSession(now: start)
        first.pause(now: start + 3)

        let (second, _, notifier) = makeViewModel(sessionStorage: storage)
        second.restoreOrStartSession(now: start + 1000)
        defer { second.stop() }

        #expect(second.isPaused)
        #expect(second.pomodoroManager.state == .Work)
        #expect(second.timeLeft == "7 sec")
        #expect(notifier.scheduled.isEmpty)

        second.resume(now: start + 1000)
        #expect(notifier.scheduled.map(\.seconds) == [7, 11, 21])
    }

    @Test func startsNewSessionWhenNothingIsSaved() {
        let storage = SessionStorage(defaults: makeDefaults())
        let (viewModel, _, _) = makeViewModel(sessionStorage: storage)
        viewModel.restoreOrStartSession(now: start)
        defer { viewModel.stop() }
        #expect(viewModel.pomodoroManager.state == .Work)
        #expect(viewModel.timeLeft == "10 sec")
    }
}

// MARK: - PomodoroSettings

struct PomodoroSettingsTests {

    @Test func defaultsWhenNothingIsStored() {
        #expect(PomodoroSettings.load(from: makeDefaults()) == PomodoroSettings())
    }

    @Test func loadsStoredValues() {
        let defaults = makeDefaults()
        defaults.set(50, forKey: PomodoroSettings.Key.workMinutes)
        defaults.set(10, forKey: PomodoroSettings.Key.breakMinutes)
        defaults.set(2, forKey: PomodoroSettings.Key.rounds)
        defaults.set(true, forKey: PomodoroSettings.Key.demoMode)
        #expect(PomodoroSettings.load(from: defaults)
                == PomodoroSettings(workMinutes: 50, breakMinutes: 10, rounds: 2, demoMode: true))
    }

    @Test func makeManagerUsesMinutesOrSecondsInDemoMode() {
        let manager = PomodoroSettings(workMinutes: 25, breakMinutes: 5, rounds: 3).makeManager()
        #expect(manager.workDuration == 25 * 60)
        #expect(manager.pauseDuration == 5 * 60)
        #expect(manager.rounds == 3)

        let demo = PomodoroSettings(workMinutes: 25, breakMinutes: 5, rounds: 3, demoMode: true).makeManager()
        #expect(demo.workDuration == 25)
        #expect(demo.pauseDuration == 5)
    }
}
