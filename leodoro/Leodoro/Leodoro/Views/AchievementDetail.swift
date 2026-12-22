import SwiftUI

struct AchievementDetail: View {
    
    @Environment(ProgressStore.self) private var progressStore
    @State var achievement: Achievement

    private var isUnlocked: Bool { progressStore.isUnlocked(achievement) }

    var body: some View {
        ScrollView {
            VStack {
                Image(achievement.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 400, height: 300)
                    .padding(.top, 30)
                    .grayscale(isUnlocked ? 0 : 1)
                
                VStack {
                    Text(isUnlocked ? "Achievement Unlocked" : "Achievement Locked")
                        .foregroundColor(.white)
                        .padding(20)
                }.background(isUnlocked ? .pomodoroGreen : .pomodoroRed).cornerRadius(20).padding(20)
                
                VStack(alignment: .leading) {
                    Text(achievement.title)
                        .font(.title)
                    
                    HStack {
                        Text(achievement.description)
                        Spacer()
                    }.font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    if !isUnlocked {
                        Text("Finish \(achievement.requiredPomodoros) pomodoros to unlock (\(progressStore.completedPomodoros)/\(achievement.requiredPomodoros)).")
                            .font(.subheadline)
                            .padding(.top, 5)
                    }

                    Divider()
                    
                    Text("\(achievement.points.formatted()) Points")
                        .font(.title2)
                    Spacer()
                }.padding(20)
            }
        }
        .navigationTitle(achievement.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    AchievementDetail(achievement: achievements[0])
        .environment(ProgressStore())
}
