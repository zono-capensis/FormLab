<p align="center">
  <img src="assets/icon/app_icon.png" alt="FormLab App Icon" width="120" />
</p>

<h1 align="center">FormLab</h1>

<p align="center">
  <strong>Offline-first adaptive personal trainer & progressive overload tracker for Android.</strong>
</p>

<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-%3E%3D3.50-02569B?logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-%5E3.14.3-0175C2?logo=dart&logoColor=white" alt="Dart" /></a>
  <a href="https://developer.android.com"><img src="https://img.shields.io/badge/Platform-Android%20(minSdk%2026)-3DDC84?logo=android&logoColor=white" alt="Platform: Android" /></a>
  <a href="https://github.com/zono-capensis/FormLab/releases/tag/v1.5.0"><img src="https://img.shields.io/badge/Release-v1.5.0-2DD4BF" alt="Release v1.5.0" /></a>
  <a href="#license"><img src="https://img.shields.io/badge/License-MIT-0D9488" alt="License: MIT" /></a>
</p>

---

## Overview

**FormLab** is a mobile training companion built with Flutter and local SQLite storage designed to make progressive overload effortless—even with zero connectivity. From 10-second morning readiness check-ins and smart offline routine generation to live exercise swaps, ghost-set history, and estimated 1RM analytics, every interaction is engineered for speed on the gym floor.

FormLab is the training pillar of the unified personal health suite alongside **[ChefLab](https://github.com/zono-capensis)** (high-protein recipe discovery) and **[MacroLab](https://github.com/zono-capensis)** (nutrition & macro tracking), exchanging structured daily training summaries and post-workout deep links seamlessly on-device.

> Looking for step-by-step guides and integration contracts? Visit the **[FormLab GitHub Wiki](https://github.com/zono-capensis/FormLab/wiki)** (source files in [`docs/wiki/`](docs/wiki/)).

---

## Features

- **5-Tab Navigation & System Theme Submenu:** Navigate seamlessly across **Today, Workout, Mobility, Progress, and Settings** with `IndexedStack` state preservation, **`ThemeMode.system`** as the default theme persisted in `shared_preferences` (**System / Light / Dark**), an organized **Settings submenu** and navigation drawer (**Appearance & Language**, **Profile & Joint Safety**, **Training & Mesocycles**, **Integrations & Wearables**), and instant **System / Español / English** localization via `flutter_localizations` and `intl`.
- **Gemini AI Coach (BYOK — Optional):** Bring your own Google AI Studio key stored strictly on-device with **dynamic model discovery** (`GET /v1beta/models` filtering `generateContent` text models and prioritizing lightweight Flash models aligned with ChefLab), an in-Settings **Test** button with live diagnostics and a dynamic model picker dropdown, `25s` chat / `20s` test timeouts, automatic model fallback on `HTTP 503`/`429`/`404`/timeouts/empty responses, and `parts` parsing that omits internal `thought: true` blocks with generous `maxOutputTokens` (`512` test / `1024` chat) for thinking and preview models. Runs 100% offline when no key is set.
- **Photo Routine & Park Equipment Scanner (Offline OCR):** Snap a photo from Camera or Gallery (or paste text manually) of outdoor biosaludable park signs, gym machine boards, or printed workouts; powered by 100% offline **Google ML Kit Text Recognition** and a bilingual ES/EN synonym + fuzzy matcher (`PhotoRoutineScannerService`), FormLab detects the environment (`Park`/`Gym`/`Home`/`Pool`), separates cardio equipment into Cardio suggestions, respects Joint-Safe / Low-Impact mode, and lets you review/tweak exercises before saving a ready-to-train routine.
- **Routine Builder, Aquatic Catalog & Offline Visual Guides:** Generate balanced 2–5 day splits completely offline (Full Body, Upper/Lower, or PPL + Upper/Lower) filtered by equipment and training environment (**Gym**, **Park**, **Home**, **Pool**) with automatic **Joint-Safe / Low-Impact** prioritization—or craft custom routines with drag-and-drop reordering, a 36-exercise catalog (including bilingual low-impact pool exercises), posture cues, **hybrid offline visual exercise guides** (bundled asset playback or animated 2-phase biomechanical vector loops with Pause/Resume & `0.5x`/`1x` speed), live swaps, and complementary finishers.
- **Active Session, Plate Calculator & Double Progression:** Log sets in seconds with **one-tap inline previous-session auto-fill**, a built-in **barbell Plate Calculator** (`20` / `15` / `10 kg` or custom bar with visual per-side plate loading), **advanced set types** (`normal`, `warmup`, `dropset`, `failure`, `myorep`), optional **RIR / RPE logging**, **superset grouping**, an automatic **Double Progression & Autoregulation Engine** (`ProgressionEngineService` recommending weight jumps, +1 rep targets, or 2-session stall mini-deloads with one-tap apply), a timestamp-resilient background rest timer (`-15s` / `+15s` / `Skip`), and a cardio/treadmill tracker with editable MET/ACSM calorie estimation.
- **Periodization & Mesocycles:** Configure 4–6 week training blocks with an optional final **Deload Week** from the **Workout** tab or **Settings** (create, advance week, pause/resume, restart); during deload weeks, FormLab automatically scales back recommended loads (~12.5%) and trims working sets in active sessions to dissipate accumulated fatigue.
- **Ghost History, Body Recovery Map & Analytics:** Surface your last completed weight and reps inline as tappable ghost benchmarks (`Last: 60 kg × 8`), inspect an **interactive Front & Back Muscle Recovery Map** across 11 muscle groups (72–96 h RIR/RPE-weighted decay + morning check-in soreness penalty, tap any muscle for 7-day sets and low-impact exercise lookup), visualize weekly volume trends and muscle distribution via native `CustomPaint` charts, track per-exercise **estimated 1RM (Epley formula)** and automatic PR badges (strictly excluding `warmup` sets from effective volume, fatigue, 1RM, and PRs), and correlate sleep/readiness against lifted volume.
- **Body Composition Profile & MacroLab Biometric Sync (`v1.6`):** Go beyond raw BMI with `BodyCompositionClassifier` combining weight, height, optional **body fat %**, **training goal** (`fat_loss`, `recomposition`, `muscle_gain`, `maintenance`), **muscle base** (`beginner`, `intermediate`, `advanced`), or a quick self-assessed composition picker (*Lean/Athletic*, *Average*, *High body fat*). Muscular high-BMI lifters are **never** falsely locked into low-impact mode, while high-body-fat / overweight beginners automatically receive low-impact joint protection (machines, cables, pool, elliptical/bike/walking cardio). Sync directly from **MacroLab** via backward-compatible JSON import or `formlab://profile?weight=...&height=...&bf=...&goal=...` deep link with newer-local-data confirmation and last-sync timestamp tracking.
- **Ecosystem Sync & Android Health Connect Biometrics:** Export structured daily training payloads (`"source": "formlab"`, `"schemaVersion": 1`) designed for **MacroLab** JSON import and `macrolab://sync?payload=...` interoperability, launch **ChefLab** directly via `cheflab://recipes` deep links with graceful clipboard fallback, and opt into real **Android Health Connect** sync (`HealthConnectReadinessService` via `health`) to read **Sleep hours/stages**, **Resting Heart Rate (RHR)**, and **HRV (RMSSD)**—automatically pre-filling the morning check-in with a *"Synced with Health Connect"* badge while degrading cleanly to manual check-in if unavailable or denied.
- **Wear OS Companion Module (`wear_os/`):** Lightweight standalone Flutter module for round Wear OS watches (e.g., Galaxy Watch) with its own `pubspec.yaml` so the phone APK stays lean. Features a current-exercise tracker, big `+1 Set` button, timestamp rest timer with haptic feedback (`HapticFeedback`), Next/Finish controls, and a `WearSyncPayload` JSON contract paired with `WearOsSyncService` (`MethodChannel` / Wear Data Layer API bridge).
- **Readiness & Mobility:** Complete a 10-second morning check-in (sleep hours, quality, energy, stress, sore muscles, plus optional Health Connect RHR/HRV biometrics) to compute a 0–100 recovery traffic light (Optimal / Maintenance / Deload), paired with 5 guided postural micro-routines featuring step-by-step timers and midpoint side-switch cues.

---

## Screenshots

| Home & Readiness | Active Session & Ghost History | Progress & 1RM Analytics |
| :---: | :---: | :---: |
| ![Home & Readiness](docs/screenshots/home.png) | ![Active Session](docs/screenshots/session.png) | ![Progress & Analytics](docs/screenshots/analytics.png) |

> Screenshot assets are maintained in [`docs/screenshots/`](docs/screenshots/README.md).

---

## Architecture & Ecosystem Integration

FormLab follows a modular **feature-first** Flutter architecture (`lib/core/` + `lib/features/{today,workout,mobility,progress,settings}`) backed by an **offline-first SQLite** database (`sqflite`, schema v7) with automatic exercise and mobility seeding. All core training, double progression, analytics, and exercise substitution logic executes locally with zero external runtime dependencies.

```mermaid
flowchart LR
    FL["FormLab\n(Workouts · Cardio · Readiness)"]
    ML["MacroLab\n(Calories & Macros)"]
    CL["ChefLab\n(High-Protein Recipes)"]
    HC["Health Connect\n(Sleep · RHR · HRV · minSdk 26)"]
    WO["Wear OS Companion\n(wear_os/ · Galaxy Watch)"]

    FL -- "JSON export (source: formlab, schemaVersion: 1)\n& macrolab://sync?payload=..." --> ML
    ML -- "Biometric profile JSON (v1.6)\n& formlab://profile?weight=...&bf=...&goal=..." --> FL
    FL -- "cheflab://recipes?filter=high_protein\n&post_workout=true&kcal_burned=..." --> CL
    HC -- "Opt-in biometrics\n(Sleep · RHR · HRV)" --> FL
    FL <-- "WearSyncPayload JSON\n(Wear Data Layer MethodChannel)" --> WO
```

For full payload definitions and URI query parameters, see the **[Ecosystem Sync Guide](docs/wiki/Ecosystem-Sync.md)**, the **[Wear OS Companion README](wear_os/README.md)**, or the **[GitHub Wiki](https://github.com/zono-capensis/FormLab/wiki/Ecosystem-Sync)**.

---

## Getting Started

### Prerequisites
- **Flutter SDK** `>= 3.50` (Dart `^3.14.3`)
- **Android SDK** (`minSdk 26`, target Android 16 / API 36)

### Local Development
```bash
# 1. Install dependencies
flutter pub get

# 2. Generate EN/ES localization delegates
flutter gen-l10n

# 3. Run on a connected Android device or emulator
flutter run

# 4. Build an Android release APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Testing

FormLab ships with **97 automated unit and widget tests** covering MacroLab JSON export & bidirectional biometric profile sync contracts (`formlab://profile?...` + legacy JSON backward compatibility), `BodyCompositionClassifier` high-BMI muscular override & strategy adaptation, ChefLab deep link URI formatting, Health Connect biometrics sync & readiness adjustments, `WearSyncPayload` / `WearOsSyncService` companion contracts, dynamic Gemini model discovery (`listModels`), thinking-part (`thought: true`) parsing, `503`/timeout fallback & API key testing, 5-tab navigation, `ThemeMode.system` default & `SharedPreferences` persistence, structured Settings drawer/submenu filtering, SQLite persistence (`sqflite_common_ffi`, schema v7), barbell plate calculation, warmup analytics exclusion, double progression & RIR/RPE autoregulation, mesocycle deload adjustments, muscle fatigue recovery mapping, offline visual posture guides, photo OCR park/gym routine matching, bilingual aquatic pool exercises, routine generation, live swaps, readiness/mobility flows, Epley 1RM analytics, and live EN/ES locale switching.

```bash
# Static analysis
flutter analyze

# Full unit & widget test suite
flutter test
```

---

## Release Signing

Release builds in [`android/app/build.gradle.kts`](android/app/build.gradle.kts) automatically load signing credentials from `android/key.properties` when present, and safely fall back to `debug` signing so local and CI builds never break. Both `android/key.properties` and `*.jks` / `*.keystore` files are excluded via `.gitignore`.

1. Generate an upload keystore:
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copy [`android/key.properties.example`](android/key.properties.example) to `android/key.properties` and populate `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`.
3. Build signed distribution artifacts:
   ```bash
   flutter build appbundle --release
   flutter build apk --release
   ```

---

## Documentation & Wiki

- **[FormLab Wiki](https://github.com/zono-capensis/FormLab/wiki)** — Full product guides and integration docs.
- **[Quick-Start Tutorial](docs/wiki/Quick-Start-Tutorial.md)** — Create your first routine, log a ghost-history session, inspect progress, and sync with MacroLab.
- **[Ecosystem Sync](docs/wiki/Ecosystem-Sync.md)** — JSON schema contract (`source: "formlab"`, `schemaVersion: 1`) and deep link specs for MacroLab & ChefLab.

---

## License

This project is licensed under the **MIT License**. See the repository metadata or contact the maintainer for commercial or redistribution inquiries.
