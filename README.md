# reFresh

A native macOS daily planner, evolved from [simply](https://github.com/poyrazcandas/simply). The rites are fixed. Checking them lights up a nervous system.

**Sanctum** is the main screen, and it guides today one step at a time. Say how you slept, how much energy you have and what the day is for, and it suggests a plan of 6 to 15 rites that you can change. Then it shows the next rite with a reason, a timer where one helps, and an easy version for rough days. "All rites" (⌘L) brings back the full lists.

The figure is the readout: each stat is labelled at the part of the body it lights (Focus in the brain, Energy at the heart, Discipline down the spine, Calm in the gut, Social in the arms, Body in the legs, Brain Fog around the head). Hover a rite to preview what it changes, click to keep it.

**Codex** lists every rite against every stat. Click a rite for why, how and your own history with it, or a stat to rank by it.

**Insights** shows the last year, what goes together with your better days, streaks and your day lines.

## How a day works

- Morning rites open 05:00–11:59, day 12:00–19:59, night 20:00–04:59. Day rites are always visible, and Morning / Day / Night override the clock.
- A day ends at 05:00, not midnight, so a night rite checked at 01:00 counts for the evening it belongs to.
- With a plan, Day Readiness is the share of the plan you kept. Without one, it is 100% at 15 rites: 5 morning, 5 day and 5 night. Extra rites still raise the other stats.
- "Not today" stops suggesting a rite but leaves it open, so skipping never raises the score.
- The suggestion rules live in `Models/DayPlan.swift` and the text for each rite in `Models/RiteGuide.swift`. Nothing leaves your Mac.
- Weather marks are negative. Rest days never break a streak.

## Shortcuts

| Keys | Action |
| --- | --- |
| ⌘1 ⌘2 ⌘3 | Sanctum, Codex, Insights |
| ⌘[ ⌘] ⌘T | Previous day, next day, today |
| ⇧⌘M ⇧⌘D ⇧⌘N ⇧⌘A | Morning, day, night, follow the clock |
| ⌘L | Switch between the guided day and all rites |
| ⌘Z ⇧⌘Z | Undo and redo a rite, plan, rating or rest day |
| ⇧⌘E | Export tracker.json |

## Running it

Open `reFresh.xcodeproj` in Xcode and press Run. Needs macOS 14+.

```
xcodebuild -project reFresh.xcodeproj -scheme reFresh -configuration Debug -derivedDataPath build build
open build/Build/Products/Debug/reFresh.app
```

## Tests

```
xcodebuild test -project reFresh.xcodeproj -scheme reFresh -derivedDataPath build -destination 'platform=macOS'
```

The tests compile the app's sources directly and use a temporary folder, so they never launch the app or open your tracker.

## Data

Everything lives in `~/Library/Application Support/reFresh/`. `tracker.json` is the live file and `tracker.backup.json` is a copy from the last launch or the start of the day, whichever is later. If `tracker.json` cannot be read it is kept as `tracker.unreadable-<time>.json` and the backup is restored.

The first launch copies simply's tracker and never writes back to it. To run a debug build on a copy of the data, set `REFRESH_DATA_DIR` to another folder.
