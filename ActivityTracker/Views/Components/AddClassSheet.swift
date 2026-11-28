import SwiftData
import SwiftUI

/// Adds a one-off class that isn't part of a tuition's weekly routine.
struct AddClassSheet: View {
    let initialDay: Date

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<Tuition> { $0.isArchived == false }, sort: \Tuition.sortOrder)
    private var tuitions: [Tuition]

    @State private var tuitionID: UUID?
    @State private var day: Date
    @State private var time = TimeText.date(17 * 60)
    @State private var alreadyDone = false

    init(initialDay: Date) {
        self.initialDay = initialDay
        _day = State(initialValue: initialDay)
    }

    var body: some View {
        NavigationStack {
            Form {
                if tuitions.isEmpty {
                    Text("Add a tuition first, from the Tuitions tab.")
                        .foregroundStyle(Theme.muted)
                } else {
                    Section {
                        Picker("Tuition", selection: $tuitionID) {
                            ForEach(tuitions) { tuition in
                                Text(tuition.name).tag(Optional(tuition.id))
                            }
                        }
                        DatePicker("Date", selection: $day, displayedComponents: .date)
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                        Toggle("Already done", isOn: $alreadyDone)
                    } footer: {
                        Text("For extra or one-off classes. Regular classes come from each tuition's routine.")
                    }
                }
            }
            .navigationTitle("Add a class")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        guard let tuition = tuitions.first(where: { $0.id == tuitionID }) else { return }
                        SessionActions.addClass(for: tuition, on: day, minuteOfDay: TimeText.minute(of: time), alreadyDone: alreadyDone, in: context)
                        dismiss()
                    }
                    .disabled(tuitionID == nil)
                }
            }
            .onAppear {
                if tuitionID == nil {
                    tuitionID = tuitions.first?.id
                    if let first = tuitions.first?.slots.first { time = TimeText.date(first.minuteOfDay) }
                }
            }
        }
        .tint(Theme.pink)
    }
}
