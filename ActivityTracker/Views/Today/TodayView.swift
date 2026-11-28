import Combine
import SwiftData
import SwiftUI

/// The dashboard: today's activities, one tap to complete, with shortcuts to the
/// calendar and progress pages.
struct TodayView: View {
    var selectTab: (AppTab) -> Void

    @Environment(\.modelContext) private var context
    @Environment(CalendarService.self) private var calendarService
    @Query(filter: #Predicate<Activity> { $0.isArchived == false }, sort: \Activity.sortOrder)
    private var activities: [Activity]

    @AppStorage("showCalendarEvents") private var showCalendarEvents = true
    @State private var today = Date.now
    @State private var showingNewActivity = false

    private var calendar: Calendar { .current }

    var body: some View {
        NavigationStack {
            ScrollView {
                if activities.isEmpty {
                    StarterView(onAddCustom: { showingNewActivity = true })
                        .padding()
                } else {
                    dashboard
                        .padding()
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(today.formatted(.dateTime.weekday(.wide)))
            .navigationDestination(for: Date.self) { DayDetailView(day: $0) }
            .navigationDestination(for: Activity.self) { ActivityDetailView(activity: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        ManageActivitiesView()
                    } label: {
                        Label("Manage activities", systemImage: "list.bullet")
                    }
                    Button {
                        showingNewActivity = true
                    } label: {
                        Label("New activity", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingNewActivity) {
                ActivityEditorView(activity: nil)
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                today = .now
            }
            .onAppear { today = .now }
        }
    }

    private var dashboard: some View {
        let calculator = ProgressCalculator(calendar: calendar)
        let snapshots = activities.map { $0.snapshot(calendar: calendar) }
        let todayProgress = calculator.progress(on: today, for: snapshots)
        let week = calendar.weekInterval(containing: today)
        let month = calendar.monthInterval(containing: today)

        return VStack(alignment: .leading, spacing: 24) {
            TodaySummaryCard(
                date: today,
                progress: todayProgress,
                streak: calculator.perfectDayStreak(for: snapshots, today: today)
            )

            WeekStrip(days: calculator.dailyProgress(in: week, for: snapshots), today: today)

            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Today", detail: "Tap an activity when it's done.")
                DayChecklist(day: today, activities: activities)
            }

            HStack(spacing: 12) {
                Button { selectTab(.progress) } label: {
                    PeriodShortcut(
                        title: "This week",
                        summary: calculator.summary(in: week, for: snapshots, today: today),
                        symbol: "chart.bar.fill"
                    )
                }
                Button { selectTab(.calendar) } label: {
                    PeriodShortcut(
                        title: "This month",
                        summary: calculator.summary(in: month, for: snapshots, today: today),
                        symbol: "calendar"
                    )
                }
            }
            .buttonStyle(.plain)

            if showCalendarEvents && calendarService.hasAccess {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "On your calendar")
                    CalendarEventsList(day: today)
                }
            }
        }
        .sensoryFeedback(.success, trigger: todayProgress.isPerfect) { _, isPerfect in isPerfect }
    }
}

private struct TodaySummaryCard: View {
    let date: Date
    let progress: DayProgress
    let streak: Int

    var body: some View {
        HStack(spacing: 20) {
            ZStack {
                ProgressRing(progress: progress.rate ?? 0, lineWidth: 12)
                VStack(spacing: 0) {
                    Text("\(progress.completed)")
                        .font(.title.bold())
                        .contentTransition(.numericText())
                    Text("of \(progress.total)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 96, height: 96)

            VStack(alignment: .leading, spacing: 6) {
                Text(date.formatted(.dateTime.month(.wide).day()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(message)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                if streak > 0 {
                    Label("\(streak)-day perfect streak", systemImage: "flame.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var message: String {
        switch (progress.completed, progress.total) {
        case (_, 0): "A free day. Enjoy it."
        case (0, _): "Let's get started."
        case let (done, total) where done == total: "All done for today!"
        case let (done, total) where total - done == 1: "Just one to go."
        case let (done, total): "\(total - done) left today."
        }
    }
}

private struct PeriodShortcut: View {
    let title: String
    let summary: PeriodSummary
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: symbol)
                    .foregroundStyle(Color.accentColor)
            }
            Text(summary.rate.percentText)
                .font(.title.bold())
            ProgressView(value: summary.rate ?? 0)
                .tint(.accentColor)
            Text("\(summary.completed) of \(summary.total) done")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
    }
}
