# Activity Tracker

A personalized daily activity tracker for iOS that works fully offline. All data is stored locally on the device. There is no account, no server and no tracking.

## Principles

- **Offline-first:** every feature works with no network connection.
- **Local data:** your activities live on your device only.
- **Personalized:** you define your own activities, goals and routines.

## Tech stack

| Area | Choice | Why |
| --- | --- | --- |
| Language | Swift 6 | Native, safe, first-class iOS support |
| UI | SwiftUI | Less code, built-in accessibility and Dynamic Type |
| Local storage | SwiftData (SQLite underneath) | Native on-device persistence with no server |
| Notifications | UserNotifications (local) | Daily reminders without a backend |
| Widgets | WidgetKit | Home and lock screen glance at today's progress |
| Optional | HealthKit | Import steps and workouts, only if the user opts in |
| Testing | Swift Testing + XCUITest | Unit and UI tests |

Minimum target: iOS 17 (required for SwiftData).

## Roadmap

- [ ] Xcode project and app skeleton
- [ ] Data model: Activity, Entry, Goal
- [ ] Today view: log an activity in two taps
- [ ] History and streaks
- [ ] Local reminders
- [ ] Home screen widget
- [ ] Export and import backup (JSON file)
- [ ] Optional HealthKit import

## Getting started

Requirements: a Mac with Xcode 16 or later.

```bash
git clone https://github.com/whyshadeed/activity-tracker.git
cd activity-tracker
open ActivityTracker.xcodeproj
```

The Xcode project is not added yet. See the roadmap.

## License

MIT. See [LICENSE](LICENSE).
