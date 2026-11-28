import SwiftData
import SwiftUI

@main
struct KhaepApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Tuition.self, Session.self])
    }
}
