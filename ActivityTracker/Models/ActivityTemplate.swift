import Foundation

/// Starter activities offered on first launch.
struct ActivityTemplate: Identifiable {
    let name: String
    let symbol: String
    let color: ActivityColor
    let weekdays: Set<Int>
    let minuteOfDay: Int?

    var id: String { name }

    static let starters: [ActivityTemplate] = [
        ActivityTemplate(name: "Morning workout", symbol: "figure.run", color: .orange, weekdays: Schedule.weekdays, minuteOfDay: 7 * 60),
        ActivityTemplate(name: "Drink 2L of water", symbol: "drop.fill", color: .teal, weekdays: Schedule.everyDay, minuteOfDay: nil),
        ActivityTemplate(name: "Read 20 minutes", symbol: "book.fill", color: .indigo, weekdays: Schedule.everyDay, minuteOfDay: 21 * 60),
        ActivityTemplate(name: "Meditate", symbol: "brain.head.profile", color: .purple, weekdays: Schedule.everyDay, minuteOfDay: nil),
        ActivityTemplate(name: "Journal", symbol: "pencil", color: .pink, weekdays: Schedule.everyDay, minuteOfDay: 22 * 60),
        ActivityTemplate(name: "Weekly review", symbol: "checkmark.seal.fill", color: .green, weekdays: [1], minuteOfDay: 18 * 60),
    ]

    func makeActivity(sortOrder: Int) -> Activity {
        Activity(
            name: name,
            symbol: symbol,
            color: color,
            weekdays: weekdays,
            hasTime: minuteOfDay != nil,
            minuteOfDay: minuteOfDay ?? 480,
            sortOrder: sortOrder
        )
    }
}
