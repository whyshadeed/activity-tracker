import SwiftData
import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(CalendarService.self) private var calendarService
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query(sort: \Activity.sortOrder) private var activities: [Activity]

    @AppStorage("showCalendarEvents") private var showCalendarEvents = true
    @State private var syncedMessage: String?

    var body: some View {
        Form {
            Section {
                LabeledContent("Access", value: statusText)

                if calendarService.canAsk {
                    Button("Connect Calendar") {
                        Task { await calendarService.requestAccess() }
                    }
                } else if !calendarService.hasAccess {
                    Button("Open iOS Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }

                if calendarService.hasAccess {
                    Toggle("Show my events in the app", isOn: $showCalendarEvents)
                    Button("Sync activities to Calendar now") {
                        calendarService.syncAll(activities)
                        try? context.save()
                        let count = activities.filter { $0.syncToCalendar && $0.hasTime && !$0.isArchived }.count
                        syncedMessage = calendarService.lastError ?? "Synced \(count) activities."
                    }
                    if let syncedMessage {
                        Text(syncedMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Calendar")
            } footer: {
                Text("Timed activities with \"Add to Calendar\" on are saved as repeating events in a calendar named \"\(CalendarService.trackerCalendarTitle)\". Any account you've added to iOS Calendar (iCloud, Google, Outlook) appears in the app's calendar pages.")
            }

            Section("Your data") {
                Text("Activities and history are stored only on this iPhone. There is no account and nothing is uploaded.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .onAppear { calendarService.refreshStatus() }
    }

    private var statusText: String {
        switch calendarService.status {
        case .fullAccess: "Full access"
        case .writeOnly: "Add events only"
        case .denied: "Denied"
        case .restricted: "Restricted"
        case .notDetermined: "Not connected"
        default: "Unknown"
        }
    }
}
