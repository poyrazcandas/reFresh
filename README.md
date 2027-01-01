# reFresh

A native macOS daily planner, evolved from [simply](https://github.com/poyrazcandas/simply). The rites are fixed. Checking them lights up a nervous system.

**Sanctum** is the main screen, and it needs as few clicks as possible. There is nothing to plan or answer first:

- **Three routines** (morning, day, night) hold the things you want to keep every day, as a chain where each step cues the next. The one for the current time is open, and one button finishes it. Forgot last night's? One click the next morning.
- **This week** has a tile for each thing you do a few times a week, such as gym, basketball and running. One click logs today. Missing a day never lowers the score.
- Pursuit steps that are due show up below by themselves, at most two a day. **Log something else** finds any other rite by typing.

The "…" menu holds the rest: change the routines, weekly targets and bedtime, plan more for today, show the full lists (⌘L), or take a rest day.

**Pursuits** are the things you keep doing, like basketball or playing in a band. Short, medium and long term goals live inside one, so reaching a goal never ends it: the app shows how far you came and asks what is next. A pursuit also has weekly steps with their own days, time and place, one number to follow, and dated notes. Up to three are active and the rest are paused. Up to two steps that are still due this week join your day, under "Your pursuits". The design follows published research, listed with sources under "Why it works this way" in the tab.

The figure is the readout, in game points rather than measurements. Each stat is labelled at the part of the body it lights (Focus in the brain, Energy at the heart, Discipline down the spine, Calm in the gut, Social in the arms, Body in the legs, Brain Fog around the head). Hover a rite to preview what it changes, click to keep it.

**Combos** are three related things kept on one day, such as a shower, teeth and face for "Squeaky clean". Each of the nine lights the body in its own way when it lands and leaves a quiet trace for the rest of the day. Three on one day make the whole body radiant. The line under the figure shows what has landed and what is one step away. They are a bonus and never change the score.

**Codex** lists every rite against every stat. Click a rite for why, how and your own history with it, or a stat to rank by it. Search finds rites by name or category.

**Insights** shows the last year, what goes together with your better days, how strong each habit has become, and your day lines. A habit gets stronger with every day it is kept, and one miss barely moves it.

## How a day works

- Morning rites open 05:00–11:59, day 12:00–19:59, night 20:00–04:59. Day rites are always visible, and Morning / Day / Night override the clock.
- A day ends at 05:00, not midnight, so a night rite checked at 01:00 counts for the evening it belongs to.
- Day Readiness is the share of today's routine steps, pursuit steps and anything you planned on top that you kept. Weekly activities raise the body stats but never count against a day. Older days without a plan keep their scoring: 100% at 15 rites.
- Coffee and hard training are timed from your bedtime.
- Pursuit steps have weekly targets, Monday to Sunday, instead of daily ones. A step with chosen days is offered on them, and later in the week if one was missed. One short week in four does not end a run of weeks. A step marked as hard on the body is never offered the day after another hard one, on a rough day or within four hours of bedtime.
- A step can be the same as a rite. Then ticking the rite counts for the pursuit, and there is nothing to tick twice. Other steps count toward the day but do not change the body stats.
- "Not today" stops suggesting a rite but leaves it open, so skipping never raises the score.
- Every rite belongs to a block (morning, day, night) and a category inside it. In the full lists the categories start folded and still show what is planned or done.
- Activities that need gear or a venue are only suggested by themselves once you have done them. You can always add them.
- Combos are worked out from what is ticked, so nothing extra is saved. They live in `Models/Combo.swift` and are drawn in `Views/ComboEffects.swift`.
- Routines, weekly targets, bedtime rules and habit strength live in `Models/Routine.swift`, and the studies behind the rite texts in `Models/RiteEvidence.swift`.
- The suggestion rules live in `Models/DayPlan.swift`, and the weekly rules for pursuits in `Models/Pursuit.swift`. Rites and their texts are in `Models/RiteCatalog.swift`, `Models/RiteGuide.swift` and `Models/MoreRites.swift`. Nothing leaves your Mac.
- Weather marks are negative. Rest days never weaken a habit.

## Shortcuts

| Keys | Action |
| --- | --- |
| ⌘1 ⌘2 ⌘3 ⌘4 | Sanctum, Pursuits, Codex, Insights |
| ⌘[ ⌘] ⌘T | Previous day, next day, today |
| ⇧⌘M ⇧⌘D ⇧⌘N ⇧⌘A | Morning, day, night, follow the clock |
| ⌘↩ | Finish the current routine |
| ⌘L | Switch between the simple day and all rites |
| ⌘Z ⇧⌘Z | Undo and redo a rite, plan, rating, rest day or pursuit change |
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

The first launch copies simply's tracker and never writes back to it. To run a debug build on a copy of the data, set `REFRESH_DATA_DIR` to another folder. `REFRESH_CLOCK_HOURS` moves its clock ahead.
