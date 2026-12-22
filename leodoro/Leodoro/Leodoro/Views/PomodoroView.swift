import SwiftUI

struct PomodoroView: View {

    @Environment(\.dismiss) private var dismiss
    @State var viewModel: PomodoroViewModel
    @State private var isStopConfirmationShowing = false

    init(progressStore: ProgressStore? = nil, settings: PomodoroSettings = .load()) {
        _viewModel = State(initialValue: PomodoroViewModel(
            pomodoroManager: settings.makeManager(),
            progressStore: progressStore,
            notifier: PhaseNotifier(),
            sessionStorage: SessionStorage()
        ))
    }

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

            if !viewModel.unlockedAchievements.isEmpty {
                Text("🏆 Unlocked: " + viewModel.unlockedAchievements.map(\.title).joined(separator: ", "))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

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
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if viewModel.isRunning {
                        Button("Stop", role: .destructive) {
                            isStopConfirmationShowing = true
                        }
                    } else {
                        Button("Done") {
                            dismiss()
                        }
                    }
                }
            }
            .confirmationDialog("Stop this session?",
                                isPresented: $isStopConfirmationShowing,
                                titleVisibility: .visible) {
                Button("Stop Session", role: .destructive) {
                    viewModel.stop()
                    dismiss()
                }
                Button("Keep Going", role: .cancel) {}
            } message: {
                Text("Pomodoros you already finished are kept.")
            }
            // A running session can only be ended with the Stop button, not by swiping the sheet away.
            .interactiveDismissDisabled(viewModel.isRunning)
            .task {
                viewModel.restoreOrStartSession()
            }
            .onDisappear {
                viewModel.stopTimer()
            }
    }
}

#Preview {
    PomodoroView()
}
