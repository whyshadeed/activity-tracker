import SwiftData
import SwiftUI

@main
struct ActivityTrackerApp: App {
    @State private var calendarService = CalendarService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(calendarService)
        }
        .modelContainer(for: [Activity.self, Completion.self])
    }
}
