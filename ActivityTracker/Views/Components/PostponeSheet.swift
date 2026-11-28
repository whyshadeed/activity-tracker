import SwiftData
import SwiftUI

struct PostponeSheet: View {
    let item: SessionItem

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var hasNewDate = true
    @State private var newDate: Date
    @State private var time: Date

    init(item: SessionItem) {
        self.item = item
        let calendar = Calendar.current
        let base = max(calendar.addingDays(1, to: item.occurrence.day), calendar.startOfDay(for: .now))
        _newDate = State(initialValue: base)
        _time = State(initialValue: TimeText.date(item.occurrence.minuteOfDay))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent(item.tuition.name, value: item.occurrence.day.formatted(.dateTime.weekday(.wide).day().month()))
                }
                Section {
                    Toggle("Move to a new date", isOn: $hasNewDate.animation())
                    if hasNewDate {
                        DatePicker("New date", selection: $newDate, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(hasNewDate
                         ? "A make-up class is added on the new date. Earnings count it once you mark it done."
                         : "Marked as postponed. You can add the make-up class later.")
                }
            }
            .navigationTitle("Postpone class")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Postpone") {
                        SessionActions.postpone(
                            item.occurrence, tuition: item.tuition,
                            to: hasNewDate ? newDate : nil,
                            minuteOfDay: TimeText.minute(of: time),
                            in: context
                        )
                        dismiss()
                    }
                }
            }
        }
        .tint(Theme.pink)
        .presentationDetents([.large])
    }
}
