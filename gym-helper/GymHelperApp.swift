import SwiftUI

@main
struct GymHelperApp: App {
    @StateObject private var healthManager = HealthManager.shared

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .task {
                    await healthManager.requestAuthorization()
                }
                .accentColor(Theme.primary)
        }
    }
}
