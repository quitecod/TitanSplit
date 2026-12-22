# TitanSplit

<p align="center">
  <img src="TitanSplit/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="TitanSplit Logo" width="140" />
</p>

A SwiftUI iOS workout tracker built around a 6-day strength split with rest-day recovery tracking, automatic PR detection, rest timers, and lift progression charts.

## Features (v1)
- **Today View**: Mon–Sun day switcher, completion ring, live volume counter (kg), `±2.5 kg` weight / `±1` rep steppers, auto-triggered floating rest timer (`60s`–`180s`), session notes, and Saturday recovery checklist.
- **Weekly Split View**: Full 7-day breakdown with prescribed weights, muscle group tags, and weekly set totals.
- **Progress View**: 7-day volume & session KPIs, PR Wall with Epley estimated 1RM, Swift Charts progression graph, split optimization insights, and session history.
- **Local Persistence**: Saves completed sessions, personal records, and recovery checklist locally via JSON.

## Workout Split

| Day | Muscle Group | Exercises & Prescribed Weights (kg) |
| --- | --- | --- |
| Mon | Legs | Squats (40/60/80, 100 kg PR 3–4 reps), Front Leg Curls (60/70/80), Reverse Leg Curls (50/60/70), Calf Raises (30/40/50) |
| Tue | Back | Lat Pulldown (60/70/80), Seated Row (40/50/60), Barbell Row (40/60/80) |
| Wed | Chest | Flat Bench Press (40/60/80), Incline Dumbbell Press (20/22.5/25), Chest Fly (40/50/60) |
| Thu | Arms | Dumbbell Curl (15/18/20), Hammer Curl (20/23/25), Reverse Grip Biceps Curl (10/20/25), Forearms (30/40/50), Finger Extensors (10 single set) |
| Fri | Shoulders & Tris | Dumbbell Shoulder Press (18/20/22.5), Lateral Raises (8/10/12.5), Face Pullover (30/40/50), Barbell Shrugs (40/60/80), Triceps Pushdown (40/50/60) |
| Sat | Off | Rest / Recovery |
| Sun | Posterior Chain | Deadlift ladder (60 → 80 → 100 → 120 → 140 → 160 → 180) |

## Setup
Open `TitanSplit.xcodeproj` in Xcode (or Swift Playgrounds) and run on iOS Simulator or your iPhone.
