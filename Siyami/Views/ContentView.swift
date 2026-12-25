import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: FastingStore
    @EnvironmentObject private var notificationManager: NotificationManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TimerView()
                .tabItem {
                    Label("المؤقت", systemImage: "timer")
                }
                .tag(0)

            ScheduleView()
                .tabItem {
                    Label("الجدول والتنبيه", systemImage: "bell.badge.fill")
                }
                .tag(1)

            HistoryView()
                .tabItem {
                    Label("سجلي", systemImage: "chart.bar.fill")
                }
                .tag(2)

            SettingsView()
                .tabItem {
                    Label("الإعدادات", systemImage: "gearshape.fill")
                }
                .tag(3)
        }
        .tint(store.phase == .eating ? AppTheme.emerald : AppTheme.amber)
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                notificationManager.refreshStatus()
                store.refreshWaterDayIfNeeded()
            }
        }
    }
}
