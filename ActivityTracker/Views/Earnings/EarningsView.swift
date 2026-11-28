import SwiftData
import SwiftUI

/// Classes completed and expected earnings (completed classes × rate) for a chosen period.
struct EarningsView: View {
    enum Period: String, CaseIterable, Identifiable {
        case week = "Week"
        case month = "Month"
        case custom = "Custom"
        case allTime = "All time"
        var id: String { rawValue }
    }

    @Query(sort: \Tuition.sortOrder) private var tuitions: [Tuition]
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency

    @State private var period: Period = .month
    @State private var anchor = Date.now
    @State private var customStart = Calendar.current.monthInterval(containing: .now).start
    @State private var customEnd = Date.now

    private var calendar: Calendar { .current }

    var body: some View {
        let today = calendar.startOfDay(for: .now)
        let calculator = EarningsCalculator(calendar: calendar)
        let plans = tuitions.map { $0.plan(calendar: calendar) }
        let interval = periodInterval(plans: plans, calculator: calculator, today: today)
        let summary = calculator.summary(for: plans, in: interval, today: today)
        let byID = Dictionary(uniqueKeysWithValues: tuitions.map { ($0.id, $0) })
        let rows = summary.tuitions
            .filter { $0.completed + $0.postponed + $0.cancelled + $0.unmarked + $0.upcoming > 0 }
            .sorted { $0.earned > $1.earned }
        let maxEarned = rows.map(\.earned).max() ?? 0

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Period", selection: $period) {
                        ForEach(Period.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    switch period {
                    case .week, .month:
                        PeriodHeader(title: title(interval), onPrevious: { step(-1) }, onNext: { step(1) }, onToday: { anchor = .now })
                    case .custom:
                        VStack(spacing: 0) {
                            DatePicker("From", selection: $customStart, displayedComponents: .date)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                            Divider().padding(.leading, 14)
                            DatePicker("To", selection: $customEnd, displayedComponents: .date)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                        }
                        .card(radius: 14)
                    case .allTime:
                        Text("Since \(interval.start.formatted(.dateTime.day().month(.wide).year()))")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity)
                    }

                    EarningsHero(summary: summary, currency: currency, range: rangeText(interval))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        StatTile(title: "Postponed", value: "\(summary.postponed)", symbol: "arrow.uturn.right.circle.fill", tint: Theme.postponed)
                        StatTile(title: "Cancelled", value: "\(summary.cancelled)", symbol: "xmark.circle.fill", tint: Theme.cancelled)
                        StatTile(title: "Not marked yet", value: "\(summary.unmarked)", symbol: "questionmark.circle.fill", tint: Theme.pinkDeep)
                        StatTile(title: "Still to come", value: "\(summary.upcoming)", symbol: "calendar", tint: Theme.pink)
                    }

                    if summary.upcoming > 0 {
                        Label {
                            Text("If the \(summary.upcoming) remaining classes happen, this period comes to **\(summary.projected.money(currency))**.")
                        } icon: {
                            Image(systemName: "sparkles").foregroundStyle(Theme.pink)
                        }
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(radius: 14)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "By tuition", detail: "Classes done × rate per class.")
                        if rows.isEmpty {
                            Text("No classes in this period.")
                                .foregroundStyle(Theme.muted)
                        }
                        ForEach(rows) { totals in
                            if let tuition = byID[totals.tuitionID] {
                                NavigationLink(value: tuition) {
                                    BreakdownRow(tuition: tuition, totals: totals, maxEarned: maxEarned, currency: currency)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Earnings")
            .navigationDestination(for: Tuition.self) { TuitionDetailView(tuition: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
            }
        }
        .tint(Theme.pink)
    }

    private func periodInterval(plans: [TuitionPlan], calculator: EarningsCalculator, today: Date) -> DateInterval {
        switch period {
        case .week: calendar.weekInterval(containing: anchor)
        case .month: calendar.monthInterval(containing: anchor)
        case .custom: calendar.interval(from: customStart, through: customEnd)
        case .allTime: calculator.allTimeInterval(for: plans, today: today)
        }
    }

    private func title(_ interval: DateInterval) -> String {
        if period == .month { return anchor.formatted(.dateTime.month(.wide).year()) }
        return rangeText(interval)
    }

    private func rangeText(_ interval: DateInterval) -> String {
        let last = calendar.addingDays(-1, to: interval.end)
        return "\(interval.start.formatted(.dateTime.day().month(.abbreviated))) – \(last.formatted(.dateTime.day().month(.abbreviated).year()))"
    }

    private func step(_ direction: Int) {
        let component: Calendar.Component = period == .week ? .weekOfYear : .month
        anchor = calendar.date(byAdding: component, value: direction, to: anchor) ?? anchor
    }
}

private struct EarningsHero: View {
    let summary: EarningsSummary
    let currency: String
    let range: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Expected earnings")
                .font(.subheadline.weight(.semibold))
                .opacity(0.9)
            Text(summary.earned.money(currency))
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(summary.completed)")
                    .font(.title2.bold())
                    .monospacedDigit()
                Text(summary.completed == 1 ? "class completed" : "classes completed")
                    .font(.subheadline)
                Spacer()
                Text(range)
                    .font(.caption)
                    .opacity(0.85)
            }
        }
        .foregroundStyle(Theme.onPink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct BreakdownRow: View {
    let tuition: Tuition
    let totals: TuitionTotals
    let maxEarned: Decimal
    let currency: String

    var body: some View {
        let fraction = maxEarned > 0 ? NSDecimalNumber(decimal: totals.earned / maxEarned).doubleValue : 0
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Circle().fill(tuition.color.color).frame(width: 10, height: 10)
                Text(tuition.name)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text(totals.earned.money(currency))
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.pinkSoft)
                    Capsule().fill(tuition.color.color).frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 6)
            HStack {
                Text("\(totals.completed) × \(totals.rate.money(currency))")
                    .monospacedDigit()
                Spacer()
                if totals.postponed > 0 { Text("\(totals.postponed) postponed") }
                if totals.unmarked > 0 { Text("\(totals.unmarked) not marked").foregroundStyle(Theme.pinkDeep) }
            }
            .font(.caption)
            .foregroundStyle(Theme.muted)
        }
        .padding(14)
        .card(radius: 16)
        .contentShape(Rectangle())
    }
}
