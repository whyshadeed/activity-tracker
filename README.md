# Activity Tracker

A personal iOS app for tracking your daily activities by week and by month. You tick activities off with one tap as you go. The app works with your iPhone's Calendar and works fully offline. Your data stays on your device. There is no account, no server and no tracking.

## What it does

**Today (the home screen)**
- A ring showing how much of today is done, plus your perfect-day streak.
- This week as seven small rings. Tap any day to see or update it.
- Today's activities, timed ones first. **One tap marks an activity as done**, with a haptic tick. Tap again to undo.
- "Other activities": activities not due today that you did anyway. Tap them too.
- "This week" and "This month" cards that open the Progress and Calendar pages.
- Today's events from your own calendars (iCloud, Google, Outlook or any account added to iOS Calendar).

**Calendar**
- **Month view**: every day is shaded by how much you got done, and a dot marks days with calendar events.
- **Week view**: one row per activity and one column per day. Tap any circle to tick off or back-fill a day.
- Below either view you see the selected day's checklist and calendar events.

**Progress**
- Week and month totals: completion %, done count, perfect days and your best streak.
- A daily completion chart.
- A breakdown per activity. Tap one for its full record: current streak, best streak, last-30-day rate, a 16-week history grid and recent completions.

**Activities**
- Name, icon, colour, days of the week (with Every day, Weekdays and Weekends presets), and an optional time and duration.
- **Add to Calendar**: a timed activity becomes a repeating event in an "Activity Tracker" calendar. It then shows up wherever your calendar syncs.
- Reorder, archive (hides the activity but keeps its history), restore or delete.
- On first launch you can pick from a set of starter activities.

## Tech stack

| Area | Choice |
| --- | --- |
| Language | Swift 6 |
| UI | SwiftUI, Swift Charts |
| Local storage | SwiftData |
| Calendar | EventKit (on-device iOS Calendar) |
| Testing | Swift Testing |

Minimum target: iOS 17.

## Project layout

```
ActivityTracker/
  App/          App entry point, tab bar, preview data
  Models/       Activity and Completion (SwiftData), colours, starter templates
  Core/         Progress and streak maths, date helpers (plain Swift, unit tested)
  Services/     CalendarService: reads events, writes repeating activity events
  Views/
    Today/      Dashboard, week strip, day detail, first-launch picker
    Calendar/   Month grid, week grid
    Progress/   Week/month stats and chart, per-activity history
    Activities/ Editor, manage list
    Settings/   Calendar access and sync
ActivityTrackerTests/  Tests for the progress and streak rules
```

### How progress is counted

- An activity counts on a day if it is scheduled that day, or if you did it that day anyway.
- Days before you created an activity don't count, unless you back-fill one.
- Today is never counted as missed, so a streak stays alive until the day is over.
- Unscheduled days don't break a streak. Example: a weekdays-only habit keeps its streak over the weekend.

## Getting started

Requirements: a Mac with Xcode 16 or later, and an iPhone on iOS 17 or later (or the Simulator).

```bash
git clone https://github.com/whyshadeed/activity-tracker.git
cd activity-tracker
open ActivityTracker.xcodeproj
```

1. In Xcode, select the **ActivityTracker** target, open **Signing & Capabilities** and choose your **Team**. A free Apple ID works for installing on your own phone. If Xcode says the bundle ID is taken, change `com.whyshadeed.ActivityTracker` to something unique.
2. Pick your iPhone or a Simulator and press **Run** (⌘R).
3. To run the unit tests, press **Test** (⌘U).

The first time you turn on "Add to Calendar", or tap **Connect Calendar** in Settings, iOS asks for calendar access.

## Roadmap

- [x] Xcode project and app skeleton
- [x] Data model: Activity, Completion
- [x] Today dashboard with one-tap completion
- [x] Month and week calendars
- [x] Weekly and monthly progress, streaks, per-activity history
- [x] Calendar sync (EventKit)
- [ ] Local reminders
- [ ] Interactive home and lock screen widget (tick off without opening the app)
- [ ] Export and import backup (JSON file)
- [ ] Optional HealthKit import

## License

MIT. See [LICENSE](LICENSE).
