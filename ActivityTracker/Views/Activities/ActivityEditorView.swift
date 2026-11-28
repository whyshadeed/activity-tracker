import SwiftData
import SwiftUI

/// Create or edit an activity: name, icon, colour, days, optional time and calendar sync.
struct ActivityEditorView: View {
    let activity: Activity?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(CalendarService.self) private var calendarService

    @State private var name: String
    @State private var symbol: String
    @State private var color: ActivityColor
    @State private var weekdays: Set<Int>
    @State private var hasTime: Bool
    @State private var time: Date
    @State private var durationMinutes: Int
    @State private var syncToCalendar: Bool
    @State private var confirmingDelete = false

    private var calendar: Calendar { .current }

    init(activity: Activity?) {
        self.activity = activity
        let minute = activity?.minuteOfDay ?? 8 * 60
        _name = State(initialValue: activity?.name ?? "")
        _symbol = State(initialValue: activity?.symbol ?? "star.fill")
        _color = State(initialValue: activity?.color ?? .blue)
        _weekdays = State(initialValue: activity?.weekdaySet ?? Schedule.everyDay)
        _hasTime = State(initialValue: activity?.hasTime ?? false)
        _time = State(initialValue: Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: .now) ?? .now)
        _durationMinutes = State(initialValue: activity?.durationMinutes ?? 30)
        _syncToCalendar = State(initialValue: activity?.syncToCalendar ?? false)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSave: Bool { !trimmedName.isEmpty && !weekdays.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        ActivityIcon(symbol: symbol, color: color.color, size: 48)
                        TextField("Activity name", text: $name)
                            .font(.title3.weight(.semibold))
                            .submitLabel(.done)
                    }
                    .padding(.vertical, 4)
                }

                Section("Colour") {
                    ColorPickerRow(selection: $color)
                }

                Section("Icon") {
                    SymbolPickerGrid(selection: $symbol, tint: color.color)
                }

                Section {
                    WeekdayPicker(selection: $weekdays)
                    HStack {
                        presetButton("Every day", Schedule.everyDay)
                        presetButton("Weekdays", Schedule.weekdays)
                        presetButton("Weekends", Schedule.weekends)
                    }
                } header: {
                    Text("Repeats")
                } footer: {
                    Text(Schedule.describe(weekdays))
                }

                Section {
                    Toggle("Set a time", isOn: $hasTime.animation())
                    if hasTime {
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                        Stepper("Duration: \(durationMinutes) min", value: $durationMinutes, in: 5...480, step: 5)
                    }
                } header: {
                    Text("Time")
                }

                Section {
                    Toggle("Add to Calendar", isOn: $syncToCalendar)
                        .disabled(!hasTime)
                        .onChange(of: syncToCalendar) { _, isOn in
                            guard isOn, !calendarService.hasAccess else { return }
                            Task {
                                let granted = await calendarService.requestAccess()
                                if !granted { syncToCalendar = false }
                            }
                        }
                } header: {
                    Text("Calendar")
                } footer: {
                    Text(hasTime
                         ? "Adds a repeating event to the \"\(CalendarService.trackerCalendarTitle)\" calendar, so it shows up wherever your calendar syncs."
                         : "Set a time to add this activity to your calendar.")
                }

                if activity != nil {
                    Section {
                        Button("Delete activity", role: .destructive) { confirmingDelete = true }
                    }
                }
            }
            .navigationTitle(activity == nil ? "New activity" : "Edit activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!canSave)
                }
            }
            .confirmationDialog("Delete \"\(trimmedName)\"?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete activity and its history", role: .destructive, action: delete)
            } message: {
                Text("To keep the history, archive it from Manage activities instead.")
            }
        }
    }

    private func presetButton(_ title: String, _ days: Set<Int>) -> some View {
        Button(title) { weekdays = days }
            .buttonStyle(.bordered)
            .tint(weekdays == days ? color.color : .secondary)
            .font(.footnote)
            .frame(maxWidth: .infinity)
    }

    private func save() {
        let components = calendar.dateComponents([.hour, .minute], from: time)
        let minute = (components.hour ?? 8) * 60 + (components.minute ?? 0)

        let target: Activity
        if let activity {
            target = activity
        } else {
            let count = (try? context.fetchCount(FetchDescriptor<Activity>())) ?? 0
            target = Activity(name: trimmedName, symbol: symbol, color: color, weekdays: weekdays, sortOrder: count)
            context.insert(target)
        }
        target.name = trimmedName
        target.symbol = symbol
        target.colorName = color.rawValue
        target.weekdays = weekdays.sorted()
        target.hasTime = hasTime
        target.minuteOfDay = minute
        target.durationMinutes = durationMinutes
        target.syncToCalendar = hasTime && syncToCalendar

        calendarService.sync(target)
        try? context.save()
        dismiss()
    }

    private func delete() {
        guard let activity else { return }
        try? calendarService.removeEvent(for: activity)
        context.delete(activity)
        try? context.save()
        dismiss()
    }
}

private struct ColorPickerRow: View {
    @Binding var selection: ActivityColor

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(ActivityColor.allCases) { option in
                    Button {
                        selection = option
                    } label: {
                        Circle()
                            .fill(option.color.gradient)
                            .frame(width: 32, height: 32)
                            .overlay {
                                if option == selection {
                                    Image(systemName: "checkmark")
                                        .font(.footnote.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.rawValue.capitalized)
                    .accessibilityAddTraits(option == selection ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
        }
    }
}

private struct SymbolPickerGrid: View {
    @Binding var selection: String
    let tint: Color

    static let symbols = [
        "star.fill", "figure.run", "figure.walk", "dumbbell.fill", "figure.yoga", "bicycle",
        "figure.pool.swim", "tennisball.fill", "book.fill", "pencil", "graduationcap.fill", "brain.head.profile",
        "drop.fill", "fork.knife", "cup.and.saucer.fill", "pills.fill", "heart.fill", "bed.double.fill",
        "leaf.fill", "sun.max.fill", "moon.fill", "sparkles", "music.note", "paintbrush.fill",
        "laptopcomputer", "briefcase.fill", "phone.fill", "house.fill", "cart.fill", "dollarsign.circle.fill",
        "camera.fill", "gamecontroller.fill", "pawprint.fill", "globe", "flame.fill", "checkmark.seal.fill",
    ]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(Self.symbols, id: \.self) { symbol in
                Button {
                    selection = symbol
                } label: {
                    Image(systemName: symbol)
                        .font(.system(size: 18))
                        .frame(width: 40, height: 40)
                        .foregroundStyle(symbol == selection ? Color.white : Color.primary)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(symbol == selection ? tint : Color(.tertiarySystemFill))
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(symbol)
            }
        }
        .padding(.vertical, 4)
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
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .foregroundStyle(isOn ? Color.white : Color.primary)
                        .background(Circle().fill(isOn ? Color.accentColor : Color(.tertiarySystemFill)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}
