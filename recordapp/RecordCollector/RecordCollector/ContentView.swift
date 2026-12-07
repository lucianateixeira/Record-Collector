import SwiftUI

struct ContentView: View {
    @State private var isAppLoading = true
    @State private var showMainApp = false

    var body: some View {
        ZStack {
            if isAppLoading {
                OpeningSplashView()
                    .task {
                        try? await Task.sleep(for: .seconds(3.5))
                        withAnimation { isAppLoading = false }
                    }
            } else if !showMainApp {
                HomeWelcomeView {
                    withAnimation { showMainApp = true }
                }
            } else {
                MyRecordsView()
            }
        }
    }
}

// MARK: - Splash
struct OpeningSplashView: View {
    var body: some View {
        ZStack {
            Color.customDarkBlue.ignoresSafeArea()
            Image("icon1")
                .resizable()
                .scaledToFit()
                .frame(width: 200, height: 200)
        }
    }
}

// MARK: - Welcome
struct HomeWelcomeView: View {
    var getStartedAction: () -> Void

    var body: some View {
        ZStack {
            Color.customBeige.ignoresSafeArea()

            VStack(spacing: 25) {
                Spacer()

                Text("hello")
                    .font(.custom(AppFont.heading, size: 70, relativeTo: .largeTitle))
                    .foregroundColor(.customDarkBlue)

                Image("logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 250, height: 250)

                Spacer()

                Button(action: getStartedAction) {
                    Text("get started")
                        .font(.custom(AppFont.body, size: 28, relativeTo: .headline))
                        .foregroundColor(.customSoftPink)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.customDarkBlue)
                        .cornerRadius(10)
                }
                .padding(.horizontal, 35)
                .padding(.bottom, 40)
            }
        }
    }
}

#Preview {
    ContentView()
}
