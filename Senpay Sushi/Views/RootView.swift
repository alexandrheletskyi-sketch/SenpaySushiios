import SwiftUI

struct RootView: View {
    @Environment(AuthManager.self) private var auth
    @State private var showSplash = true

    var body: some View {
        Group {
            if showSplash {
                SplashView()
            } else {
                if auth.isAuthenticated {
                    MainTabView()
                } else {
                    ContentView()
                }
            }
        }
        .task {
            if auth.session == nil {
                await auth.restoreSession()
            }

            try? await Task.sleep(nanoseconds: 1_800_000_000)

            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showSplash = false
                }
            }
        }
    }
}
