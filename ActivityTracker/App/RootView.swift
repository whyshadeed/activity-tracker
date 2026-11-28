import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case today, calendar, tuitions, earnings
}

struct RootView: View {
    @State private var tab: AppTab = .today

    var body: some View {
        TabView(selection: $tab) {
            TodayView(selectTab: { tab = $0 })
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
                .tag(AppTab.today)

            CalendarScreen()
                .tabItem { Label("Calendar", systemImage: "calendar") }
                .tag(AppTab.calendar)

            TuitionsView()
                .tabItem { Label("Tuitions", systemImage: "person.2.fill") }
                .tag(AppTab.tuitions)

            EarningsView()
                .tabItem { Label("Earnings", systemImage: "banknote.fill") }
                .tag(AppTab.earnings)
        }
        .tint(Theme.pink)
    }
}

#Preview {
    RootView()
        .modelContainer(PreviewData.container)
}
