import SwiftData
import SwiftUI

/// Reorder, archive, edit and delete activities.
struct ManageActivitiesView: View {
    @Environment(\.modelContext) private var context
    @Environment(CalendarService.self) private var calendarService
    @Query(sort: \Activity.sortOrder) private var allActivities: [Activity]

    @State private var editing: Activity?
    @State private var showingNew = false

    private var active: [Activity] { allActivities.filter { !$0.isArchived } }
    private var archived: [Activity] { allActivities.filter(\.isArchived) }

    var body: some View {
        List {
            Section {
                ForEach(active) { activity in
                    row(activity)
                        .swipeActions(edge: .trailing) {
                            Button("Archive", systemImage: "archivebox") { setArchived(activity, true) }
                                .tint(.orange)
                        }
                }
                .onMove(perform: move)
            } header: {
                Text("Active")
            } footer: {
                Text("Drag to reorder. Archiving hides an activity but keeps its history.")
            }

            if !archived.isEmpty {
                Section("Archived") {
                    ForEach(archived) { activity in
                        row(activity)
                            .swipeActions(edge: .trailing) {
                                Button("Delete", systemImage: "trash", role: .destructive) { delete(activity) }
                                Button("Restore", systemImage: "arrow.uturn.backward") { setArchived(activity, false) }
                                    .tint(.green)
                            }
                    }
                }
            }
        }
        .navigationTitle("Activities")
        .toolbar {
            EditButton()
            Button("New activity", systemImage: "plus") { showingNew = true }
        }
        .sheet(item: $editing) { ActivityEditorView(activity: $0) }
        .sheet(isPresented: $showingNew) { ActivityEditorView(activity: nil) }
    }

    private func row(_ activity: Activity) -> some View {
        Button {
            editing = activity
        } label: {
            HStack(spacing: 12) {
                ActivityIcon(symbol: activity.symbol, color: activity.color.color, size: 34)
                VStack(alignment: .leading) {
                    Text(activity.name)
                        .foregroundStyle(.primary)
                    Text([activity.scheduleDescription, activity.timeDescription].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if activity.syncToCalendar {
                    Image(systemName: "calendar.badge.checkmark")
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Added to Calendar")
                }
            }
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = active
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, activity) in ordered.enumerated() {
            activity.sortOrder = index
        }
        try? context.save()
    }

    private func setArchived(_ activity: Activity, _ archived: Bool) {
        activity.isArchived = archived
        calendarService.sync(activity)
        try? context.save()
    }

    private func delete(_ activity: Activity) {
        try? calendarService.removeEvent(for: activity)
        context.delete(activity)
        try? context.save()
    }
}
