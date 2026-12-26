# TitanSplit

<p align="center">
  <img src="TitanSplit/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="TitanSplit Logo" width="140" />
</p>

A lightweight, open-source SwiftUI iOS workout tracker built for lifters chasing PRs—zero ads, zero subscriptions, and 100% local privacy.

## Features
- **5-Step Generic Onboarding**: Set your name, `kg`/`lb` unit preference, **Auto Progressive Overload**, training goal, weekly frequency (`3–6` days), equipment access, starting split template, and pinned focus lifts in under a minute.
- **Auto Progressive Overload**: When enabled, completing all prescribed sets on an exercise automatically bumps next week's top set target by `+2.5 kg` (or `+5 lb`).
- **Siri & Apple Intelligence (Foundation Models) Voice Logging**: Say *"Hey Siri, tell TitanSplit my set"* (or *"Log a set in TitanSplit"*), speak `"80 for 6"`, and on-device Apple Foundation Models parses weight & reps, asks Siri to confirm your active lift (e.g., *"Did you mean Deadlift?"*), locks the set, and automatically starts your rest timer & Live Activity.
- **Lock Screen & Dynamic Island Live Activity (with Next-Set Plates)**: Automatically starts an ActivityKit Live Activity when you complete a set, showing live rest countdown, next set weight/reps, and exact plates per side (e.g., `1:15 · Next: 140 kg (3×20/side)`) without unlocking your iPhone.
- **5-Second Readiness Mode**: Switch today's session between **Fresh (PR Mode: +1 step)**, **Normal (Prescribed)**, and **Fatigued (Smart Back-Off: -10%)** right before you lift.
- **Barbell Plate Calculator & PR Ramp Blueprint**: Visual color-coded plate breakdown per side (`20/15/10/5/2.5/1.25 kg` or `45/35/25/10/5/2.5 lb`) plus an auto-generated 5-set warm-up & PR ramp ladder you can load directly into Today's sets.
- **Editable Split Builder & 5 Built-In Templates**: Choose from **3-Day Full Body**, **4-Day Upper / Lower**, **5-Day PPL + Upper/Lower**, **6-Day Push / Pull / Legs**, or **6-Day TitanSplit Strength**, and add/remove exercises on any day.
- **Today View**: Horizontal Mon–Sun switcher, completion ring, live session volume counter, weight/rep steppers, auto-triggered floating rest timer (`60s`–`180s`), session notes, and rest-day recovery checklist.
- **Progress View**: 7-day volume & workout KPIs, PR Wall with automatic Epley estimated 1RM, **Lift Progression** area/line chart for your pinned focus lifts, **Weekly Total Volume** bar chart, and recent session history.
- **Badges & Strava-Style Social Flex Cards**: Dedicated Trophy Case with 12 earned milestones (**1–4 Plate Club**, **300 / 400 / 1000 lb Club**, **10-Ton & 50-Ton Volume**, **Consistency**) and 1-tap high-res PNG Flex Cards (including a **Transparent Story Sticker** mode for gym selfies on Instagram Stories, WhatsApp, and X).
- **Upgrade-Safe Local Persistence**: Versioned local JSON storage (`titanSplit_data.json`) with backward-compatible decoding so your workout history stays intact across updates.

## Built-In Split Templates

| Template | Days / Week | Focus |
| --- | --- | --- |
| **3-Day Full Body** | 3 | Hit every major compound 3×/week with plenty of recovery |
| **4-Day Upper / Lower** | 4 | Balanced strength & hypertrophy (2 Upper, 2 Lower) |
| **5-Day PPL + Upper/Lower** | 5 | High-frequency push/pull/legs + upper/lower hybrid |
| **6-Day Push / Pull / Legs** | 6 | Classic 2×/week PPL for high weekly volume |
| **6-Day TitanSplit Strength** | 6 | Dedicated Legs, Back, Chest, Arms, Shoulders & Tris + Sunday Deadlift ladder |

## Setup
1. Clone this repository and open `TitanSplit.xcodeproj` in Xcode.
2. Select the `TitanSplit` scheme, choose an iOS Simulator (or your Personal Team in **Signing & Capabilities** for a physical iPhone), and press `⌘R`. Lock Screen & Dynamic Island Live Activities (`TitanSplitWidgetExtension`) are pre-configured.

## Contributing
PRs, feature suggestions, and forks are welcome! Open an issue or fork the repo to customize TitanSplit for your own training.
