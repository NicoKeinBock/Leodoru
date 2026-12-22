import SwiftUI

struct AchievementRow: View {
    @Environment(ProgressStore.self) private var progressStore
    let achievement: Achievement

    var body: some View {
        ZStack {
            HStack {
                Image(achievement.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: UIScreen.main.bounds.width / 3)
                    .grayscale(progressStore.isUnlocked(achievement) ? 0 : 1)
                    .opacity(progressStore.isUnlocked(achievement) ? 1 : 0.6)
                Text(achievement.title)
                    .fontWeight(.bold)
                    .font(.title)
                    .foregroundColor(.white)
                Spacer()
            }
        }
            .frame(width: UIScreen.main.bounds.width-50)
            .frame(height: 200)
            .background(Color.white.opacity(0.2).cornerRadius(25).rotation3DEffect(
                .init(degrees: 20), axis: (x:0, y:-1, z:0))
                .padding(.vertical, 20)
                .padding(.trailing, 25))
            .padding(.horizontal)
    }
}

#Preview {
    Group {
        AchievementRow(achievement: achievements[0])
        AchievementRow(achievement: achievements[1])
    }
    .environment(ProgressStore())
}
