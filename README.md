# Khaep

A personal app for tracking the tuitions you teach. Mark each class done with one tap, note postponed or cancelled classes, and see how many classes you've completed and what you've earned for any period.

Everything is stored on your phone only. There is no account, no server and no tracking.

Khaep comes in two forms:

- **Web app (use it now):** the `docs/` folder. Open it in Safari on your iPhone and add it to your Home Screen. It gets its own icon, opens full screen, works offline and keeps your data on the phone. No Mac or Xcode needed.
- **Native iOS app:** the Xcode project. It needs a Mac with Xcode to build and install.

## Install the web app on your iPhone

1. Turn on GitHub Pages once: on GitHub, open the repository's **Settings → Pages**. Under **Build and deployment**, set **Source** to **Deploy from a branch**, pick the branch that has the `docs` folder and the **/docs** folder, then **Save**. After a minute or two the page shows the site address, usually `https://whyshadeed.github.io/activity-tracker/`.
2. On your iPhone, open that address in **Safari**.
3. Tap the **Share** button, then **Add to Home Screen**, then **Add**.
4. Open **Khaep** from your Home Screen. After the first open it works without internet.

Your data is saved in Safari's storage for that Home Screen app. Use **Earnings → ⚙︎ → Save a backup file** now and then, and **Restore from a backup file** to move to a new phone. Deleting the Home Screen app deletes its data.

## What it does

**Today (the landing page)**
- A pink card with the date and today's classes. **Tap a class to mark it done**; tap again to undo.
- The **⋯** on each class: Postpone (optionally to a new date, which adds a make-up class), Cancelled, or Clear status.
- "Earned today", plus "x of y classes done" with a progress bar.
- **Needs marking**: classes from the last two weeks that still have no status, so you can catch up quickly.
- This month so far (classes and earnings), which opens Earnings, and a peek at tomorrow.
- **+** to add a tuition or a one-off class.

**Calendar**
- A month view with a dot for each class: filled pink when done, an outline when not marked yet, blue when postponed.
- Tap any day to see and mark its classes, or add an extra class on that day.

**Tuitions**
- Add or edit each tuition: name, class or subject, **rate per class**, colour, **weekly routine** (any days and times), class length, start date and notes.
- Pause or finish a tuition to stop new classes while keeping its history and earnings.
- Each tuition has a detail page: classes and earnings this month and all time, postponed and cancelled counts, and a full history you can still edit.

**Earnings**
- Choose a week, a month, your own date range (from a start date to today, or any range), or all time.
- **Expected earnings = classes completed × rate per class**, totalled and per tuition.
- Counts of postponed, cancelled, not-yet-marked and still-to-come classes, plus a projection if the remaining classes happen.
- The currency is set in Settings (gear icon) and defaults to your iPhone's region.

## How classes are counted

- Each tuition's weekly routine creates its classes automatically from the start date. Nothing is saved for a class until you mark it.
- A class is in one of four states: not marked, done, postponed or cancelled.
- Postponing with a new date adds a make-up class on that date. Only classes marked **done** count towards earnings, so a postponed class is paid once, when its make-up is done.
- Earnings use each tuition's current rate. If you change a rate, past totals update too.

## Tech stack

| Area | Choice |
| --- | --- |
| Language | Swift 6 |
| UI | SwiftUI |
| Local storage | SwiftData (on-device only) |
| Testing | Swift Testing |

Minimum target: iOS 17.

## Project layout

```
docs/           Khaep web app: index.html (the whole app), manifest, offline service worker, icons
```

The native iOS app:

```
ActivityTracker/
  App/          App entry point, tabs, colour theme, preview data
  Models/       Tuition and Session (SwiftData), status changes, settings
  Core/         Routine, class schedule and earnings maths (plain Swift, unit tested)
  Views/
    Today/      Landing page
    Calendar/   Month grid and day agenda
    Tuitions/   List, editor, detail
    Earnings/   Period totals and per-tuition breakdown
    Components/ Class row, postpone and add-class sheets, shared pieces
    Settings/   Currency
ActivityTrackerTests/  Tests for scheduling and earnings rules
```

## Getting started

Requirements: a Mac with Xcode 16 or later, and an iPhone on iOS 17 or later (or the Simulator).

```bash
git clone https://github.com/whyshadeed/activity-tracker.git
cd activity-tracker
open ActivityTracker.xcodeproj
```

1. In Xcode, select the **ActivityTracker** target, open **Signing & Capabilities** and choose your **Team**. A free Apple ID works for installing on your own phone. If the bundle ID is taken, change `com.whyshadeed.ActivityTracker` to something unique.
2. Pick your iPhone or a Simulator and press **Run** (⌘R). The app installs as **Khaep**.
3. To run the unit tests, press **Test** (⌘U).

## Ideas for later

- Mark classes as paid and track what's still owed.
- An interactive home and lock screen widget to tick off classes without opening the app.
- Class reminders.
- Export a backup or a monthly statement.

## License

MIT. See [LICENSE](LICENSE).
