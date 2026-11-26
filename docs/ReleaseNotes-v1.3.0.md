# DailyIQAI 1.3.0 (build 6) — Release Notes

## Build 6 changes (polish after a full UI audit)

- Add Task: the primary "Add task" button showed a blank green pill because the
  gradient sat above the button's title. The label and the plus icon now show.
- Calendar: the month card no longer reserves an empty sixth week; only the
  weeks the month actually spans are drawn.
- Settings: removed a "Morning briefing" switch that was permanently on and
  disabled; "Work days" now reads "Weekdays" / "Mon-Fri" / "Every day" instead
  of a truncated list, and the list keeps a bottom inset above the home bar.
- Today: the schedule loads once per appearance instead of twice.
- Energy ring: rebuilt its dark/light refresh on the iOS 17 trait-change API and
  stopped re-running the layout pass (which could cut the fill animation short).
- Removed the leftover legacy theme aliases, the unused gradient-button helper
  and the unused animation config.
- Added screenshot UI tests for Add Task and the Pro page (light and dark).

## Build 5 changes

- Complete visual redesign, modelled on VitaMindGo: one grouped, system-native
  layout language with an emerald brand gradient, rounded hero numerals,
  icon badges and a single dark focus card.
- Today: new page header with settings entry, a large energy ring, a real
  summary row (done / focus minutes / tasks left) and one grouped schedule card
  with divider rows instead of separate cards.
- Focus timer is now the dark hero card: up next, task length, countdown,
  pause/resume, reset, and session recording.
- Calendar: month card with today highlighted, plus an Upcoming list of the
  next tasks with due dates.
- Assistant: suggestion capsules, chat bubbles with an assistant avatar and a
  composer that follows the keyboard.
- Insights: weekly score card with a completion bar, a 2×2 focus grid,
  achievement rows and an AI insight card.
- Goals: summary card with average progress and richer goal cards.
- Settings moved to a gear entry on Today (five tabs now: Today, Calendar,
  Assistant, Goals, Insights) and restyled as a grouped list with a brand card.
- Add Task redesigned as two grouped cards with a primary "Add task" button.
- Pro page restyled to match the new design system.

## Fixed earlier in this cycle

- `completedAt` is read back from the database, so completion counts and
  streaks work.
- `settings` and `statistics` tables are created, so preferences persist.
- Deferring a task keeps it pending.
- The `tasks` table has one schema shared by `TaskService` and `DataService`.

## What to test

1. Today: add a task, complete it, and check the ring, the Done/Focus/Left row
   and the schedule card update.
2. Focus card: start the timer, pause/resume, reset, and let a short session
   finish — the minutes should appear in the Today summary and Insights.
3. Calendar: switch months, confirm today is highlighted, and check the
   Upcoming list for a task with a due date.
4. Assistant: tap a suggestion capsule and send a message; the composer should
   stay above the keyboard.
5. Insights and Goals: check the score card, focus tiles, achievement rows and
   that a new goal shows a progress bar.
6. Add task: confirm the green button reads "+ Add task".
7. Settings: open it from the gear on Today, switch Dark/Light/Follow System,
   toggle haptics, and confirm the version row reads 1.3.0 (6).
