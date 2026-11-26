# DailyIQAI 1.2.0 (build 4) — Release Notes

## Build 4 changes

- Removed the unused freemium clients (`BuyservicesClient`, `HuggingFaceClient`)
  and their placeholder screen, including a hard-coded guest token and a
  placeholder API key.
- Added `PrivacyInfo.xcprivacy` to the app and the widget extension (no tracking,
  no data collection, UserDefaults access declared).
- No behaviour changes for testers; same 1.2.0 features as build 3.

## What's new

- **Focus timer is now real.** It shows the next task on your schedule and its
  length, counts down, pauses/resumes, and records the minutes you focused.
- **Today summary.** A line under the focus card shows how many tasks are done
  today and how many minutes you focused.
- **Insights use real data.** Focus minutes, weekly focus hours and peak hour
  now come from recorded focus sessions instead of being hardcoded to zero.
- **No more demo tasks.** The Today screen used to inject seven fake tasks that
  could never be completed; it now shows your real schedule and a proper empty
  state.
- **Clearer Pro screen.** The upgrade screen is now an "Included in Pro" page
  that matches the App Store listing ($9.99 one-time, no subscriptions or
  credits), with no dead purchase buttons.
- **Settings.** The Pro row is renamed and an app version row was added.

## Fixed earlier in this cycle

- `completedAt` is read back from the database, so completion counts and
  streaks work.
- `settings` and `statistics` tables are created, so preferences persist.
- Deferring a task keeps it pending (it returns on its new due date instead of
  disappearing).
- The `tasks` table now has one schema shared by `TaskService` and `DataService`,
  with a migration for existing installs.

## What to test

1. Add a task, complete it, check "1 of 1 done" and the Insights numbers.
2. Start the focus timer, let it finish (or set a short task) and confirm the
   minutes appear in Today and Insights.
3. Defer a task and confirm it is gone from today but still pending.
4. Toggle settings, quit and relaunch: values should stick.
5. Open Settings → Pro and check the copy and version row.
