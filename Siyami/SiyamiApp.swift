import SwiftUI

@main
struct SiyamiApp: App {
    @StateObject private var store = FastingStore()
    @StateObject private var notificationManager = NotificationManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(notificationManager)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(preferredScheme)
        }
    }

    private var preferredScheme: ColorScheme? {
        switch store.themeMode {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}
