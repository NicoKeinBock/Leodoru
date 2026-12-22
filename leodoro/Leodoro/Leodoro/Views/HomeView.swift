// xcode: set sdk=iOS

import SwiftUI

struct HomeView: View {
    
    @Environment(ProgressStore.self) private var progressStore
    @State var timerIsShowing: Bool = false
    
    var body: some View {
        VStack {
                
            HStack {
                Spacer()
                VStack {
                    Text("\(progressStore.points)\nPoints")
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(45)
                        .foregroundColor(.white)
                }.background(.pomodoroRed)
                    .clipShape(Corners(corner: [.bottomLeft], size: CGSize(width: 50, height: 50)))
            }
                        
            Spacer()
            
            VStackLayout(alignment: .leading, spacing: 10) {
                Text("Ready to be productive?")
                    .font(.title)
                    .fontWeight(.bold)
                Text("Complete a Pomodoro Session and collect points.")
            }.padding(20)

            Image("Pomodoro")
                .resizable() 
                .scaledToFit()
                .padding([.leading, .trailing, .bottom], 40)
            
            Button("Start Pomodoro Session") {
                timerIsShowing = true
            }.font(.largeTitle)
                .foregroundColor(.pomodoroRed)
                .padding(.bottom, 60)
            
                .sheet(isPresented: $timerIsShowing) {
                    NavigationView {
                        PomodoroView(progressStore: progressStore)
                    }
                }
        }.edgesIgnoringSafeArea(.top)
            .onAppear {
                // Reopen a session that was still running when the app was closed.
                if SessionStorage().load() != nil {
                    timerIsShowing = true
                }
            }
    }
}

#Preview {
    HomeView()
        .environment(ProgressStore())
}
