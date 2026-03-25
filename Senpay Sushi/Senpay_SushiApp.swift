import SwiftUI
import OneSignalFramework

@main
struct Senpay_SushiApp: App {
    private let authManager = AuthManager.shared
    private let cartManager = CartManager.shared

    init() {
        OneSignal.initialize("fbd988b1-0ee6-46c6-aa57-d597903dee2d")

        OneSignal.Notifications.requestPermission(
            { accepted in
                print("Push permission accepted: \(accepted)")
            },
            fallbackToSettings: true
        )
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(authManager)
                .environment(cartManager)
        }
    }
}
