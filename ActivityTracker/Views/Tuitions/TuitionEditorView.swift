import SwiftData
import SwiftUI

/// Add or edit a tuition: name, rate per class, colour and weekly routine.
struct TuitionEditorView: View {
    let tuition: Tuition?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency

    @State private var name: String
    @State private var detail: String
    @State private var rate: Decimal
    @State private var color: TuitionColor
    @State private var slots: [RoutineSlot]
    @State private var durationMinutes: Int
    @State private var startDate: Date
    @State private var notes: String
    @State private var isArchived: Bool

    // New routine slot being composed.
    @State private var newDays: Set<Int> = []
    @State private var newTime = TimeText.date(17 * 60)
    @State private var confirmingDelete = false

    private var calendar: Calendar { .current }

    init(tuition: Tuition?) {
        self.tuition = tuition
        _name = State(initialValue: tuition?.name ?? "")
        _detail = State(initialValue: tuition?.detail ?? "")
        _rate = State(initialValue: tuition?.rate ?? 0)
        _color = State(initialValue: tuition?.color ?? .rose)
        _slots = State(initialValue: tuition?.slots ?? [])
        _durationMinutes = State(initialValue: tuition?.durationMinutes ?? 60)
        _startDate = State(initialValue: tuition?.startDate ?? Calendar.current.startOfDay(for: .now))
        _notes = State(initialValue: tuition?.notes ?? "")
        _isArchived = State(initialValue: tuition?.isArchived ?? false)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name (e.g. student or family)", text: $name)
                        .font(.headline)
                    TextField("Class or subject (optional)", text: $detail)
                    HStack {
                        Text("Rate per class")
                        Spacer()
                        TextField("Rate", value: $rate, format: .currency(code: currency))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(Theme.pink)
                            .font(.body.weight(.semibold))
                    }
                }

                Section("Colour") {
                    ColorPickerRow(selection: $color)
                }

                Section {
                    if slots.isEmpty {
                        Text("No class times yet. Add at least one below, or leave empty and add classes one at a time.")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(slots, id: \.self) { slot in
                        HStack {
                            Text(calendar.weekdaySymbols[slot.weekday - 1])
                            Spacer()
                            Text(TimeText.format(slot.minuteOfDay))
                                .foregroundStyle(Theme.muted)
                                .monospacedDigit()
                        }
                    }
                    .onDelete { offsets in slots.remove(atOffsets: offsets) }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Add class time")
                            .font(.subheadline.weight(.semibold))
                        WeekdayPicker(selection: $newDays)
                        HStack {
                            DatePicker("Time", selection: $newTime, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                            Spacer()
                            Button("Add", systemImage: "plus", action: addSlots)
                                .buttonStyle(.borderedProminent)
                                .disabled(newDays.isEmpty)
                        }
                    }
                    .padding(.vertical, 4)

                    Stepper("Each class: \(durationText)", value: $durationMinutes, in: 15...240, step: 15)
                    DatePicker("Starts on", selection: $startDate, displayedComponents: .date)
                } header: {
                    Text("Weekly routine")
                } footer: {
                    Text("Classes appear on these days from the start date. Swipe a time to remove it.")
                }

                Section("Notes") {
                    TextField("Address, syllabus, parent's number…", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }

                if tuition != nil {
                    Section {
                        Toggle("Paused or finished", isOn: $isArchived)
                    } footer: {
                        Text("Stops adding new classes. Past classes and earnings are kept.")
                    }
                    Section {
                        Button("Delete tuition", role: .destructive) { confirmingDelete = true }
                    }
                }
            }
            .navigationTitle(tuition == nil ? "New tuition" : "Edit tuition")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(trimmedName.isEmpty)
                }
            }
            .confirmationDialog("Delete \(trimmedName)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete tuition and all its classes", role: .destructive, action: delete)
            } message: {
                Text("This removes its history and earnings. To keep them, turn on \"Paused or finished\" instead.")
            }
        }
        .tint(Theme.pink)
    }

    private var durationText: String {
        durationMinutes % 60 == 0 ? "\(durationMinutes / 60) h" : durationMinutes < 60 ? "\(durationMinutes) min" : "\(durationMinutes / 60) h \(durationMinutes % 60) min"
    }

    private func addSlots() {
        let minute = TimeText.minute(of: newTime)
        let added = newDays.map { RoutineSlot(weekday: $0, minuteOfDay: minute) }
        withAnimation { slots = Array(Set(slots + added)).sorted() }
        newDays = []
    }

    private func save() {
        let target: Tuition
        if let tuition {
            target = tuition
        } else {
            let count = (try? context.fetchCount(FetchDescriptor<Tuition>())) ?? 0
            target = Tuition(name: trimmedName, rate: rate, color: color, slots: slots, sortOrder: count)
            context.insert(target)
        }
        target.name = trimmedName
        target.detail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        target.rate = max(rate, 0)
        target.colorName = color.rawValue
        target.slots = slots
        target.durationMinutes = durationMinutes
        target.startDate = calendar.startOfDay(for: startDate)
        target.notes = notes
        target.isArchived = isArchived
        try? context.save()
        dismiss()
    }

    private func delete() {
        guard let tuition else { return }
        context.delete(tuition)
        try? context.save()
        dismiss()
    }
}

struct WeekdayPicker: View {
    @Binding var selection: Set<Int>
    private var calendar: Calendar { .current }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(calendar.orderedWeekdays, id: \.self) { weekday in
                let isOn = selection.contains(weekday)
                Button {
                    if isOn { selection.remove(weekday) } else { selection.insert(weekday) }
                } label: {
                    Text(calendar.veryShortSymbol(forWeekday: weekday))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .foregroundStyle(isOn ? Theme.onPink : Theme.ink)
                        .background(Circle().fill(isOn ? Theme.pink : Theme.pinkSoft))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}
