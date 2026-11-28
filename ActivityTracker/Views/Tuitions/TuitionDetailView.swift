import SwiftData
import SwiftUI

/// One tuition's record: totals, routine and full class history.
struct TuitionDetailView: View {
    let tuition: Tuition

    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency
    @State private var editing = false

    private var calendar: Calendar { .current }

    var body: some View {
        if tuition.isDeleted || tuition.modelContext == nil {
            ContentUnavailableView("Tuition deleted", systemImage: "trash")
        } else {
            content
        }
    }

    private var content: some View {
        let today = calendar.startOfDay(for: .now)
        let plan = tuition.plan(calendar: calendar)
        let calculator = EarningsCalculator(calendar: calendar)
        let allTime = calculator.totals(for: plan, in: calculator.allTimeInterval(for: [plan], today: today), today: today)
        let thisMonth = calculator.totals(for: plan, in: calendar.monthInterval(containing: today), today: today)
        let history = calculator.planner
            .occurrences(in: calculator.allTimeInterval(for: [plan], today: today), for: plan)
            .filter { $0.status != .pending || $0.day < today }
            .sorted { ($0.day, $0.minuteOfDay) > ($1.day, $1.minuteOfDay) }
            .prefix(30)
            .map { SessionItem(occurrence: $0, tuition: tuition) }

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Circle().fill(tuition.color.color).frame(width: 14, height: 14)
                        Text(tuition.name).font(.title.bold()).foregroundStyle(Theme.ink)
                    }
                    if !tuition.detail.isEmpty {
                        Text(tuition.detail).foregroundStyle(Theme.muted)
                    }
                    Text("\(tuition.rate.money(currency)) per class · \(tuition.routineDescription)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                    if tuition.isArchived {
                        Text("Paused or finished")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Theme.pinkSoft, in: Capsule())
                            .foregroundStyle(Theme.pink)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(title: "This month", value: "\(thisMonth.completed) classes", symbol: "checkmark.circle.fill")
                    StatTile(title: "Earned this month", value: thisMonth.earned.money(currency), symbol: "banknote.fill")
                    StatTile(title: "All time", value: "\(allTime.completed) classes", symbol: "sum", tint: Theme.pinkDeep)
                    StatTile(title: "Earned all time", value: allTime.earned.money(currency), symbol: "chart.line.uptrend.xyaxis", tint: Theme.pinkDeep)
                    StatTile(title: "Postponed", value: "\(allTime.postponed)", symbol: "arrow.uturn.right.circle.fill", tint: Theme.postponed)
                    StatTile(title: "Cancelled", value: "\(allTime.cancelled)", symbol: "xmark.circle.fill", tint: Theme.cancelled)
                }

                if !tuition.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        SectionHeader(title: "Notes")
                        Text(tuition.notes)
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .card(radius: 14)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "History", detail: "Most recent first. Tap to mark done, or use ⋯.")
                    if history.isEmpty {
                        Text("No classes yet.").foregroundStyle(Theme.muted)
                    } else {
                        SessionList(items: Array(history), showDate: true)
                    }
                }
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(tuition.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("Edit") { editing = true } }
        .sheet(isPresented: $editing, onDismiss: {
            if tuition.isDeleted || tuition.modelContext == nil { dismiss() }
        }) {
            TuitionEditorView(tuition: tuition)
        }
    }
}
