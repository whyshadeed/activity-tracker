import SwiftData
import SwiftUI

@main
struct TuitionTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Tuition.self, Session.self])
    }
}
