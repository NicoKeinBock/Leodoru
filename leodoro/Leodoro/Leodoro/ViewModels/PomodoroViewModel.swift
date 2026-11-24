
import Foundation
import SwiftUICore

@Observable
class PomodoroViewModel {
    var pomodoroManager: PomodoroManager
        
    var progress: Double
    var progressColor: Color
    var image: String
    var info: String
    var timeLeft: String
    var isProgressVisible: Bool

    var startDate: Date

    init(pomodoroManager: PomodoroManager) {
        isProgressVisible = true
        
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
        pomodoroManager.startSession()
        timeLeft = formatTime(time: pomodoroManager.time())
        updateView()
        
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            let elapsedTime = Int(timer.fireDate.timeIntervalSince(self.startDate))
            let timeLeft = self.pomodoroManager.time() - elapsedTime
            
            print("Timer fired, elapsed time: \(elapsedTime)")
            
            if timeLeft < 0 {
                let state = self.pomodoroManager.next()
                
                self.startDate = Date.now-1
                self.progress = 0
                self.timeLeft = self.formatTime(time: self.pomodoroManager.time())
                
                if state == .Rest {
                    timer.invalidate()
                    self.isProgressVisible = false
                 }
                
                self.updateView()
                
                print("Pomodoro finished: \(self.pomodoroManager.pomodoroFinished)")
            } else {
                self.progress = elapsedTime >= self.pomodoroManager.time() ? 1 : Double(elapsedTime)
                / Double(self.pomodoroManager.time())
                self.timeLeft = self.formatTime(time: timeLeft)
            }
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
