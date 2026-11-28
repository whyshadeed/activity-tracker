import Foundation
import SwiftData

/// One activity done on one day.
@Model
final class Completion {
    /// Start of the day the activity was done.
    var day: Date = Date.distantPast
    /// The moment it was ticked off.
    var completedAt: Date = Date.now
    var activity: Activity?

    init(day: Date, completedAt: Date = .now) {
        self.day = day
        self.completedAt = completedAt
    }
}
