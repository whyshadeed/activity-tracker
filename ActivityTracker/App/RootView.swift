import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case today, calendar, progress
}

struct RootView: View {
    @State private var tab: AppTab = .today
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CalendarService.self) private var calendarService

    var body: some View {
        TabView(selection: $tab) {
            TodayView(selectTab: { tab = $0 })
                .tabItem { Label("Today", systemImage: "checklist") }
                .tag(AppTab.today)

            CalendarScreen()
                .tabItem { Label("Calendar", systemImage: "calendar") }
                .tag(AppTab.calendar)

            ProgressScreen()
                .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
                .tag(AppTab.progress)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { calendarService.refreshStatus() }
        }
    }
}

#Preview {
    RootView()
        .environment(CalendarService())
        .modelContainer(PreviewData.container)
}
