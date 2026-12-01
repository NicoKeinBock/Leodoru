import SwiftUI

struct PomodoroView: View {

    @State var viewModel = PomodoroViewModel(pomodoroManager: PomodoroManager())

    var body: some View {
        VStack {
            Text(viewModel.info)
                .font(.title)
                .padding([.leading, .trailing], 20)
                .padding(.top, 30)
            Spacer()

            ZStack {
                CircularProgressView(progress: viewModel.progress, color: viewModel.progressColor)
                    .opacity(viewModel.isProgressVisible ? 1 : 0)

                Image(viewModel.image).resizable().scaledToFit().frame(width: 200, height: 200)
            }
            .padding(60)

            Spacer()

            Text("\(viewModel.timeLeft)")
                .font(.largeTitle)
                .bold()
                .opacity(viewModel.isProgressVisible ? 1 : 0)

            Button {
                viewModel.togglePause()
            } label: {
                Label(viewModel.isPaused ? "Resume" : "Pause",
                      systemImage: viewModel.isPaused ? "play.fill" : "pause.fill")
                    .font(.title2)
                    .bold()
                    .frame(minWidth: 160)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.progressColor)
            .padding(.top, 20)
            .padding(.bottom, 40)
            .opacity(viewModel.isProgressVisible ? 1 : 0)
            .disabled(!viewModel.isProgressVisible)
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(viewModel.progressColor.opacity(0.5))
            .task {
                viewModel.startPomodoroSession()
            }
            .onDisappear {
                viewModel.stop()
                print("pomodoro timer dismissed")
            }
    }
}

#Preview {
    PomodoroView()
}
