import Combine
import SwiftData
import SwiftUI

/// The landing page: today's date and classes in one pink card, each marked with a tap.
struct TodayView: View {
    var selectTab: (AppTab) -> Void

    @Query(sort: \Tuition.sortOrder) private var tuitions: [Tuition]
    @AppStorage(AppSettings.currencyKey) private var currency = AppSettings.defaultCurrency

    @State private var today = Calendar.current.startOfDay(for: .now)
    @State private var showingNewTuition = false
    @State private var showingAddClass = false

    private var calendar: Calendar { .current }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if tuitions.isEmpty {
                        WelcomeCard(onAdd: { showingNewTuition = true })
                    } else {
                        content
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("New tuition", systemImage: "person.badge.plus") { showingNewTuition = true }
                        Button("Add a one-off class", systemImage: "calendar.badge.plus") { showingAddClass = true }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel("Add")
                }
            }
            .sheet(isPresented: $showingNewTuition) { TuitionEditorView(tuition: nil) }
            .sheet(isPresented: $showingAddClass) { AddClassSheet(initialDay: today) }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                today = calendar.startOfDay(for: .now)
            }
            .onAppear { today = calendar.startOfDay(for: .now) }
        }
        .tint(Theme.pink)
    }

    @ViewBuilder
    private var content: some View {
        let items = Agenda.items(on: today, tuitions: tuitions)
        let unmarked = Agenda.unmarked(tuitions: tuitions, today: today)
        let month = calendar.monthInterval(containing: today)
        let monthSummary = EarningsCalculator(calendar: calendar).summary(for: tuitions.map { $0.plan(calendar: calendar) }, in: month, today: today)

        TodayCard(date: today, items: items, currency: currency, onAddClass: { showingAddClass = true })

        if !unmarked.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Needs marking", detail: "Earlier classes from the last two weeks with no status yet.")
                SessionList(items: unmarked, showDate: true)
            }
        }

        Button { selectTab(.earnings) } label: {
            MonthSnapshot(month: today, summary: monthSummary, currency: currency)
        }
        .buttonStyle(.plain)

        let tomorrow = calendar.addingDays(1, to: today)
        let upcoming = Agenda.items(on: tomorrow, tuitions: tuitions)
        if !upcoming.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Tomorrow")
                ForEach(upcoming) { item in
                    HStack(spacing: 10) {
                        Circle().fill(item.tuition.color.color).frame(width: 8, height: 8)
                        Text(item.tuition.name).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(TimeText.format(item.occurrence.minuteOfDay)).foregroundStyle(Theme.muted).monospacedDigit()
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .card(radius: 12)
                }
            }
        }
    }
}

/// The central pink box: date, progress, today's earnings, and the classes themselves.
private struct TodayCard: View {
    let date: Date
    let items: [SessionItem]
    let currency: String
    let onAddClass: () -> Void

    var body: some View {
        let done = items.filter { $0.occurrence.status == .completed }
        let active = items.filter { $0.occurrence.status != .cancelled && $0.occurrence.status != .postponed }
        let earned = done.reduce(Decimal(0)) { $0 + $1.tuition.rate }

        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(date.formatted(.dateTime.weekday(.wide)))
                        .font(.subheadline.weight(.semibold))
                        .textCase(.uppercase)
                        .opacity(0.85)
                    Text(date.formatted(.dateTime.day().month(.wide)))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(earned.money(currency))
                        .font(.title3.bold())
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("earned today")
                        .font(.caption)
                        .opacity(0.85)
                }
            }

            if items.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("No classes today.")
                        .font(.headline)
                    Button("Add a class", systemImage: "plus", action: onAddClass)
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.bordered)
                        .tint(.white)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(done.count) of \(active.count) classes done")
                        .font(.headline)
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.25))
                            Capsule().fill(Color.white)
                                .frame(width: proxy.size.width * (active.isEmpty ? 0 : CGFloat(done.count) / CGFloat(active.count)))
                        }
                    }
                    .frame(height: 8)
                    .animation(.snappy, value: done.count)
                }

                SessionList(items: items)
                Text("Tap a class when it's done. Use ⋯ to postpone or cancel.")
                    .font(.caption)
                    .opacity(0.85)
            }
        }
        .foregroundStyle(Theme.onPink)
        .padding(18)
        .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .sensoryFeedback(.success, trigger: !active.isEmpty && done.count == active.count) { _, allDone in allDone }
    }
}

private struct MonthSnapshot: View {
    let month: Date
    let summary: EarningsSummary
    let currency: String

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(month.formatted(.dateTime.month(.wide)) + " so far")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.muted)
                Text(summary.earned.money(currency))
                    .font(.title.bold())
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                Text("\(summary.completed) classes done" + (summary.unmarked > 0 ? " · \(summary.unmarked) not marked" : ""))
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .card(radius: 18)
        .accessibilityHint("Opens Earnings")
    }
}

private struct WelcomeCard: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 40))
            Text("Track your tuitions")
                .font(.title.bold())
            Text("Add each tuition with its rate per class and weekly routine. Your classes then show up here every day, ready to mark with one tap.")
                .opacity(0.9)
            Button(action: onAdd) {
                Label("Add your first tuition", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(Theme.pinkDeep)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.white)
        }
        .foregroundStyle(Theme.onPink)
        .padding(20)
        .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}
