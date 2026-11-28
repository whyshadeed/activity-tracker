import Foundation
import SwiftData

/// Sample data for SwiftUI previews only.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: Activity.self, Completion.self, configurations: config)
        let context = container.mainContext
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        for (index, template) in ActivityTemplate.starters.prefix(4).enumerated() {
            let activity = template.makeActivity(sortOrder: index)
            activity.createdAt = calendar.addingDays(-40, to: today)
            context.insert(activity)
            for offset in 1...40 where (offset + index) % 3 != 0 {
                let completion = Completion(day: calendar.addingDays(-offset, to: today))
                context.insert(completion)
                completion.activity = activity
            }
        }
        return container
    }()
}
