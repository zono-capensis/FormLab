# Welcome to the FormLab Wiki

**FormLab** is an offline-first adaptive personal trainer built with Flutter for Android. It tracks strength sessions, cardio, recovery readiness, postural mobility, and progressive overload analytics—while connecting cleanly with **MacroLab** and **ChefLab**.

---

## Wiki Pages

- **[Quick-Start Tutorial](Quick-Start-Tutorial)** — Step-by-step walkthrough: build your first routine, log a session with ghost history, inspect progress charts, and export daily data to MacroLab.
- **[Ecosystem Sync](Ecosystem-Sync)** — Technical reference for the MacroLab JSON export contract (`source: "formlab"`, `schemaVersion: 1`), `macrolab://sync?payload=...` interoperability, and `cheflab://recipes` post-workout deep links.

---

## App Map at a Glance

| Tab / Screen | Primary Purpose | Key Capabilities |
| :--- | :--- | :--- |
| **Today** | Daily command center | 10-second morning check-in, 0–100 Readiness Traffic Light, today's workout shortcut, recommended mobility break, and ChefLab post-workout link. |
| **Workout** | Training hub | Free workouts, Cardio/Treadmill MET tracker, Saved Routines, Offline Routine Generator, Manual Builder, and 30-exercise Technique Catalog. |
| **Mobility** | Postural health | 5 guided 5–8 min micro-routines (neck/traps, lower back, hips, wrists, warm-up) with step-by-step timer & side-switch alerts. |
| **Progress** | Progressive overload | Time-range KPIs (`7D`, `30D`, `90D`, `All`), weekly volume chart, muscle group split, per-exercise Epley 1RM + PR badge, and sleep vs. volume correlation. |
| **Settings** | Configuration & sync | Theme (System/Light/Dark), Language (System/Español/English), optional BYOK Gemini API Key, mobility reminder, MacroLab JSON export, Health Connect toggle, and ChefLab launcher. |

---

## Ecosystem Overview

FormLab is designed to work standalone (100% offline) or as part of the **FormLab + MacroLab + ChefLab** personal health ecosystem:

- **FormLab** records training duration, lifted volume, estimated calories burned, and daily readiness.
- **MacroLab** ingests FormLab's daily JSON summary to align nutrition and calorie targets with actual training expenditure.
- **ChefLab** receives post-workout calorie context via deep link to surface high-protein meal ideas right after a session.
