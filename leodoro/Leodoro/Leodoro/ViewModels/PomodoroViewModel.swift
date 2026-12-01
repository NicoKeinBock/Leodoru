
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

    var startDate: Date

    private var timer: Timer?
    /// Seconds already elapsed in the current phase when the timer was paused.
    private var elapsedBeforePause: TimeInterval = 0

    init(pomodoroManager: PomodoroManager) {
        isProgressVisible = true
        isPaused = false

        timeLeft = ""
        progress = 0

        progressColor = .pomodoroRed
        image = ""
        info = ""

        startDate = Date.now

        self.pomodoroManager = pomodoroManager
    }

    func startPomodoroSession() {
        startDate = Date.now
        isPaused = false
        pomodoroManager.startSession()
        timeLeft = formatTime(time: pomodoroManager.time())
        updateView()

        startTimer()
    }

    func pause() {
        guard !isPaused, timer != nil else { return }
        elapsedBeforePause = Date.now.timeIntervalSince(startDate)
        timer?.invalidate()
        timer = nil
        isPaused = true
    }

    func resume() {
        guard isPaused else { return }
        // Shift the start date so the time spent paused is not counted.
        startDate = Date.now - elapsedBeforePause
        isPaused = false
        startTimer()
    }

    func togglePause() {
        isPaused ? resume() : pause()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            self?.tick(timer)
        }
    }

    private func tick(_ timer: Timer) {
        let elapsedTime = Int(timer.fireDate.timeIntervalSince(startDate))
        let timeLeft = pomodoroManager.time() - elapsedTime

        print("Timer fired, elapsed time: \(elapsedTime)")

        if timeLeft < 0 {
            let state = pomodoroManager.next()

            startDate = Date.now-1
            progress = 0
            self.timeLeft = formatTime(time: pomodoroManager.time())

            if state == .Rest {
                stop()
                isProgressVisible = false
            }

            updateView()

            print("Pomodoro finished: \(pomodoroManager.pomodoroFinished)")
        } else {
            progress = elapsedTime >= pomodoroManager.time() ? 1 : Double(elapsedTime)
            / Double(pomodoroManager.time())
            self.timeLeft = formatTime(time: timeLeft)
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
