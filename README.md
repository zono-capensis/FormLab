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
  <a href="https://github.com/zono-capensis/FormLab/releases/tag/v1.8.5"><img src="https://img.shields.io/badge/Release-v1.8.5-2DD4BF" alt="Release v1.8.5" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-0D9488" alt="License: MIT" /></a>
</p>

---

## Overview

**FormLab** is a mobile training companion built with Flutter and local SQLite storage designed to make progressive overload effortless—even with zero connectivity. From 10-second morning readiness check-ins, preset periodized programs, and smart offline routine generation to crash-safe active session drafts, Hevy/Strong CSV migration, body tracking, weekly Gemini analysis, Android home widgets, and estimated 1RM analytics, every interaction is engineered for speed on the gym floor.

FormLab is the training pillar of the unified personal health suite alongside **[ChefLab](https://github.com/zono-capensis)** (high-protein recipe discovery) and **[MacroLab](https://github.com/zono-capensis)** (nutrition & macro tracking), exchanging structured daily training summaries, biometric profiles, and post-workout deep links seamlessly on-device.

> Looking for step-by-step guides and integration contracts? Visit the **[FormLab GitHub Wiki](https://github.com/zono-capensis/FormLab/wiki)** (source files in [`docs/wiki/`](docs/wiki/)) or see [`CHANGELOG.md`](CHANGELOG.md) for the full release history.

---

## What's New (`v1.8.0` → `v1.8.5`)

- **Exercise Library 2.0 (`v1.8.0`):** Expanded the built-in offline catalog to **100+ bilingual (ES/EN) exercises** balanced across **`gym`**, **`home`**, **`park`**, and **`pool`** environments (barbell, dumbbells, cables, machines, bodyweight, bands, kettlebells, and low-impact cardio). Each exercise includes a structured technical sheet (**primary & secondary muscles**, **difficulty**, **joint impact**, **execution steps**, and **common mistakes**) backed by **`ExerciseEquivalenceService`** to rank substitutions by **movement pattern**, primary muscle, environment, equipment, and low-impact profile.
- **Body Measurements & Private Progress Photos (`v1.8.1`):** Offline-first body measurement logging (weight, body fat %, waist, chest, arms, thighs, hip, neck, notes) with neutral trend charts respecting `kg / lb` via `WeightUnitFormatter`, plus **private local progress photos** stored exclusively in the app's private internal directory (never in the public gallery or sent to servers/AI) with side-by-side date comparison by angle (`front`, `side`, `back`).
- **Hevy & Strong CSV Importer (`v1.8.2`):** Local offline workout history migration (`ExternalWorkoutImporter`) with automatic **Hevy** / **Strong** header detection, `kg`/`lb` conversion, interactive exercise matching (link to existing catalog or auto-create custom exercises), duplicate-session prevention, and atomic SQLite transactions.
- **Preset Training Programs (`v1.8.3`):** Built-in structured programs (**Full Body 3d**, **Upper / Lower 4d**, **Push / Pull / Legs 6d**, and **Low-Impact Conditioning 3d**) with target sets/reps, RIR ranges, and deload weeks. Activating a program generates the local routine, configures the active SQLite mesocycle for **`ProgressionEngineService`**, and offers automatic low-impact substitutions via **`ExerciseEquivalenceService`** when joint protection is active.
- **Weekly AI Analysis (`v1.8.4`):** Structured 4-block weekly training review powered by **Gemini BYOK** (`WeeklyTrainingSummaryBuilder` + `GeminiCoachService`) summarizing 7-day adherence, volume distribution (`kg / lb`), PRs, `ProgressionEngineService` stalls, and recovery metrics. Includes a **"View sent data"** JSON privacy preview (strictly omitting photos, names, emails, notes, and API keys), local caching to save tokens, and a discreet medical disclaimer.
- **Android Home Screen Widgets (`v1.8.5`):** Native Android widget powered by **`home_widget`** and Kotlin **`FormLabHomeWidgetProvider`** (`formlab_home_widget.xml`) showing today's scheduled routine (or rest-day indicator), active mesocycle week, weekly sessions/streak progress, and a direct `formlab://workout` shortcut into the **Workout** tab—automatically synced on startup, session save, program activation, and language switch.

---

## Core Features

- **5-Tab Navigation, Theme & Weight Units (`kg / lb`):** Navigate across **Today, Workout, Mobility, Progress, and Settings** with `IndexedStack` state preservation, **`ThemeMode.system`** by default (**System / Light / Dark**), an organized **Settings submenu** and navigation drawer (**Appearance & Language**, **Profile & Joint Safety**, **Training & Mesocycles**, **Integrations & Wearables**), instant **System / Español / English** localization (`flutter_localizations` + `intl`), and a reactive **`kg` / `lb` unit toggle** (`WeightUnitFormatter`) across active sessions, history, OCR scanner, plate calculator, body measurements, CSV exports, and progress charts—while keeping internal SQLite storage and MacroLab JSON contracts strictly in `kg`.
- **Crash-Safe Active Session, Rest Timer Notifications & Wakelock:** Log sets in seconds with **automatic SQLite draft persistence** (`active_workout_drafts`) saved on set edits, completions, and app lifecycle transitions—showing a **Resume / Discard** unfinished session banner/dialog so Android background kills never lose progress. Includes **one-tap inline previous-session auto-fill**, a **barbell Plate Calculator** (`20` / `15` / `10 kg` or custom bar in `kg`/`lb`), **advanced set types** (`normal`, `warmup`, `dropset`, `failure`, `myorep`), optional **RIR / RPE logging**, **superset grouping**, **Double Progression & Autoregulation** (`ProgressionEngineService`), a **timestamp-resilient rest timer** with background local notifications (`flutter_local_notifications` + `ScheduledNotificationReceiver` / boot receiver + opt-in Android 13+ `POST_NOTIFICATIONS`), configurable **keep-screen-awake** during workouts (`wakelock_plus`), and a cardio/treadmill logger with editable MET/ACSM calorie estimation.
- **Routines, Custom Exercises & Offline Visual Guides:** Generate balanced 2–5 day splits offline, activate preset programs, or build custom routines with drag-and-drop reordering; create/edit/delete **custom exercises** (`isCustom = true`); inspect **hybrid offline visual exercise guides** (2-phase biomechanical vector loops with Pause/Resume & `0.5x`/`1x` speed); and swap exercises live during workouts or routine editing via `ExerciseEquivalenceService`.
- **Local JSON & CSV Backup / Restore (`DataBackupService`):** Export a versioned (`backupVersion: 2`) local `.json` backup (routines, workout sessions, sets, cardio, daily check-ins, mesocycles, custom exercises, and body measurements—**strictly excluding** Gemini API keys and private progress photos), restore and merge atomically inside a SQLite transaction via `file_picker` or pasted JSON (protecting newer local check-ins from being overwritten), export workouts to Excel/Sheets-ready `.csv` (`share_plus`), and import Hevy/Strong `.csv` history.
- **Gemini AI Coach (BYOK — Optional & Hardened):** Bring your own Google AI Studio key stored in encrypted **`flutter_secure_storage`** and transmitted strictly via the **`x-goog-api-key`** HTTP header (never in URL query parameters). Features **dynamic model discovery** (`GET /v1beta/models`), an in-Settings **Test** button and model picker dropdown, automatic model fallback on `HTTP 503`/`429`/`404`/timeouts/empty responses, thinking-block (`thought: true`) filtering, live session adjustments, and weekly structured training reviews—with a discreet medical disclaimer and 100% offline operation when no key is set.
- **Photo Routine & Park Equipment Scanner (Offline OCR):** Snap a photo from Camera or Gallery (or paste text manually) of outdoor biosaludable park signs, gym machine boards, or printed workouts; powered by 100% offline **Google ML Kit Text Recognition** and a bilingual ES/EN synonym + fuzzy matcher (`PhotoRoutineScannerService`), FormLab detects the environment, separates cardio equipment, respects Joint-Safe mode, and formats weights in the active `kg`/`lb` unit.
- **Periodization & Mesocycles:** Configure 4–6 week training blocks (manually or via Preset Programs) with an optional final **Deload Week**; during deload weeks, FormLab automatically scales back recommended loads (~12.5%) and trims working sets in active sessions to dissipate accumulated fatigue.
- **Ghost History, Body Recovery Map & Analytics:** Surface your last completed weight and reps inline as tappable ghost benchmarks, inspect an **interactive Front & Back Muscle Recovery Map** across 11 muscle groups (72–96 h RIR/RPE-weighted decay + morning check-in soreness penalty), visualize weekly volume trends and muscle distribution via native `CustomPaint` charts, track per-exercise **estimated 1RM (Epley formula)** and automatic PR badges (strictly excluding `warmup` sets), and correlate sleep/readiness against lifted volume.
- **Body Composition Profile & MacroLab Biometric Sync:** Go beyond raw BMI with `BodyCompositionClassifier` combining weight, height, optional **body fat %**, **training goal** (`fat_loss`, `recomposition`, `muscle_gain`, `maintenance`), **muscle base** (`beginner`, `intermediate`, `advanced`), or a self-assessed composition picker. Sync directly from **MacroLab** via backward-compatible JSON import or `formlab://profile?weight=...&height=...&bf=...&goal=...` deep link with newer-local-data confirmation.
- **Ecosystem Sync & Android 14+ Health Connect Biometrics:** Export structured daily training payloads (`"source": "formlab"`, `"schemaVersion": 1`) for **MacroLab** JSON import and `macrolab://sync?payload=...` interoperability, launch **ChefLab** directly via `cheflab://recipes` deep links with clipboard fallback, and opt into **Android Health Connect** sync (`HealthConnectReadinessService` via `health` with Android 14+ `ViewPermissionUsageActivity`) to read **Sleep**, **RHR**, and **HRV (RMSSD)** for morning check-ins.
- **Readiness & Mobility:** Complete a 10-second morning check-in to compute a 0–100 recovery traffic light (Optimal / Maintenance / Deload), paired with 5 guided postural micro-routines featuring step-by-step timers and midpoint side-switch cues.
- **Wear OS Companion Module & Native Kotlin Bridge (`wear_os/`):** Lightweight standalone Flutter companion app for round Wear OS smartwatches (`wear_os/android/` sharing `applicationId = com.zonocapensis.formlab`) implementing the native Kotlin **Google Play Services Wear Data Layer API** bridge (`MethodChannel('com.zonocapensis.formlab/wear_sync')`) to push active sessions (`/formlab/active_workout`) and stream watch actions (`+1 set`, `next exercise`, `finish session` on `/formlab/watch_event`).

---

## Screenshots

*Screenshots coming soon after field testing.*

---

## Architecture & Ecosystem Integration

FormLab follows a modular **feature-first** Flutter architecture (`lib/core/` + `lib/features/{today,workout,mobility,progress,settings}`) backed by an **offline-first SQLite** database (`sqflite`, schema v11) with strict schema migrations (`android:allowBackup="false"`), automatic 100-exercise and mobility seeding, active session draft recovery, body tracking tables, and custom exercise support. All core training, biomechanical equivalence, double progression, analytics, backup, CSV import, and exercise substitution logic executes locally with zero external runtime dependencies.

```mermaid
flowchart LR
    FL["FormLab\n(Workouts · Cardio · Readiness)"]
    ML["MacroLab\n(Calories & Macros)"]
    CL["ChefLab\n(High-Protein Recipes)"]
    HC["Health Connect\n(Sleep · RHR · HRV · Android 14+)"]
    WO["Wear OS Companion\n(wear_os/ · Galaxy Watch)"]
    HW["Android Home Widget\n(FormLabHomeWidgetProvider)"]

    FL -- "JSON export (source: formlab, schemaVersion: 1)\n& macrolab://sync?payload=..." --> ML
    ML -- "Biometric profile JSON (v1.6)\n& formlab://profile?weight=...&bf=...&goal=..." --> FL
    FL -- "cheflab://recipes?filter=high_protein\n&post_workout=true&kcal_burned=..." --> CL
    HC -- "Opt-in biometrics\n(Sleep · RHR · HRV)" --> FL
    FL <-- "WearSyncPayload JSON\n(MethodChannel + Wear Data Layer API)" --> WO
    FL <-- "home_widget SharedPreferences\n& formlab://workout" --> HW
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

## Testing & CI

FormLab runs **144 automated unit and widget tests** (verified on every push and pull request to `main` via [`.github/workflows/ci.yml`](.github/workflows/ci.yml) including `dart format`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`) covering:
- **Exercise Library 2.0 & Biomechanical Equivalences:** 100-exercise bilingual catalog integrity, `ExerciseEquivalenceService` movement-pattern + environment + equipment + low-impact ranking, `ExerciseDetailSheet` rendering, and in-routine swap workflows.
- **Body Measurements, Private Photos & Importers:** SQLite v10→v11 migrations, private internal photo storage (`.nomedia`) and full record+file deletion, side-by-side photo comparison UI, and **Hevy / Strong** CSV parsing, unit conversion, exercise mapping, transactional insert, and duplicate prevention.
- **Preset Programs, Weekly AI Analysis & Home Widgets:** `PresetProgramCatalog` ID validation, joint-safe adaptation and SQLite mesocycle activation, `WeeklyTrainingSummaryBuilder` privacy guarantees (omitting PII/notes/photos/keys) & empty-week handling, Gemini 4-block parsing + local caching, and `HomeWidgetSyncService` ES/EN formatting + `formlab://workout` URI routing.
- **Stability, Migrations, Backups & Security:** Strict SQLite migrations (skipping only `duplicate column name` and rethrowing real failures), transactional versioned (`backupVersion: 2`) JSON backup/restore rollback verification, active session draft recovery, `flutter_secure_storage` Gemini key migration, and `x-goog-api-key` header transmission.
- **Ecosystem, Biometrics & Core Training:** MacroLab JSON/deep-link contracts, `BodyCompositionClassifier`, ChefLab deep links, Health Connect biometrics, `WearSyncPayload`, double progression & deload autoregulation, muscle recovery map, OCR photo scanner, Epley 1RM analytics, `kg`/`lb` formatting, and live EN/ES locale switching.

```bash
# Generate localizations
flutter gen-l10n

# Check formatting
dart format --output=none --set-exit-if-changed lib test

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

- **[Changelog](CHANGELOG.md)** — Release notes from `v1.7.0` through `v1.8.5`.
- **[FormLab Wiki](https://github.com/zono-capensis/FormLab/wiki)** — Full product guides and integration docs.
- **[Quick-Start Tutorial](docs/wiki/Quick-Start-Tutorial.md)** — Create your first routine, log a ghost-history session, inspect progress, and sync with MacroLab.
- **[Ecosystem Sync](docs/wiki/Ecosystem-Sync.md)** — JSON schema contract (`source: "formlab"`, `schemaVersion: 1`) and deep link specs for MacroLab & ChefLab.

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
