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
  <a href="https://github.com/zono-capensis/FormLab/releases/tag/v1.8.0"><img src="https://img.shields.io/badge/Release-v1.8.0-2DD4BF" alt="Release v1.8.0" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-0D9488" alt="License: MIT" /></a>
</p>

---

## Overview

**FormLab** is a mobile training companion built with Flutter and local SQLite storage designed to make progressive overload effortless—even with zero connectivity. From 10-second morning readiness check-ins and smart offline routine generation to crash-safe active session drafts, custom exercises, ghost-set history, local JSON/CSV backups, and estimated 1RM analytics, every interaction is engineered for speed on the gym floor.

FormLab is the training pillar of the unified personal health suite alongside **[ChefLab](https://github.com/zono-capensis)** (high-protein recipe discovery) and **[MacroLab](https://github.com/zono-capensis)** (nutrition & macro tracking), exchanging structured daily training summaries, biometric profiles, and post-workout deep links seamlessly on-device.

> Looking for step-by-step guides and integration contracts? Visit the **[FormLab GitHub Wiki](https://github.com/zono-capensis/FormLab/wiki)** (source files in [`docs/wiki/`](docs/wiki/)).

---

## Features

- **5-Tab Navigation, Theme & Weight Units (`kg / lb`):** Navigate across **Today, Workout, Mobility, Progress, and Settings** with `IndexedStack` state preservation, **`ThemeMode.system`** by default (**System / Light / Dark**), an organized **Settings submenu** and navigation drawer (**Appearance & Language**, **Profile & Joint Safety**, **Training & Mesocycles**, **Integrations & Wearables**), instant **System / Español / English** localization (`flutter_localizations` + `intl`), and a reactive **`kg` / `lb` unit toggle** (`WeightUnitFormatter`) across active sessions, plate calculator, CSV exports, and progress charts—while keeping internal SQLite storage and MacroLab JSON contracts strictly in `kg`.
- **Crash-Safe Active Session, Rest Timer Notifications & Wakelock:** Log sets in seconds with **automatic SQLite draft persistence** (`active_workout_drafts`) saved on set edits, completions, and app lifecycle transitions—showing a **Resume / Discard** unfinished session banner/dialog so Android background kills never lose progress. Includes **one-tap inline previous-session auto-fill**, a **barbell Plate Calculator** (`20` / `15` / `10 kg` or custom bar in `kg`/`lb`), **advanced set types** (`normal`, `warmup`, `dropset`, `failure`, `myorep`), optional **RIR / RPE logging**, **superset grouping**, **Double Progression & Autoregulation** (`ProgressionEngineService`), a **timestamp-resilient rest timer** with background local notifications (`flutter_local_notifications` + opt-in Android 13+ `POST_NOTIFICATIONS`, rescheduled on `-15s`/`+15s` and cancelled on skip/finish), configurable **keep-screen-awake** during workouts (`wakelock_plus`, always disabled on exit/finish), and a cardio/treadmill logger with editable MET/ACSM calorie estimation.
- **Exercise Library 2.0 (100 Bilingual Exercises), Smart Equivalences & Offline Visual Guides (`v1.8`):** Explore **100 built-in bilingual (ES/EN) exercises** balanced across **Gym**, **Home**, **Park/Calisthenics**, and **Pool** environments covering barbells, dumbbells, cables, machines, bodyweight, resistance bands, **kettlebells**, and **low-impact cardio**—each with a structured technical sheet (**primary & secondary muscles**, **difficulty**, **joint impact**, **3–4 execution steps**, and **2–3 common mistakes**) plus **hybrid offline visual exercise guides** (bundled asset playback or 2-phase biomechanical vector loops with Pause/Resume & `0.5x`/`1x` speed). Generate balanced 2–5 day splits completely offline or build custom routines with drag-and-drop reordering, create/edit/delete **custom exercises** (`isCustom = true`), and swap exercises live during workouts or while editing routines via **`ExerciseEquivalenceService`**—prioritizing matching **movement pattern + primary muscle**, filtering by environment, available equipment, and low-impact / body composition profile with concise swap rationale badges.
- **Local JSON & CSV Backup / Restore (`DataBackupService`):** Export a full local `.json` backup (routines, workout sessions, sets, cardio, daily check-ins, mesocycles, and custom exercises—**strictly excluding** the Gemini API key for security), restore and safely merge `.json` backups via file picker (`file_picker`) or pasted JSON with a confirmation summary preview, and export workout logs to Excel/Sheets-ready `.csv` formatted in the active `kg`/`lb` unit (`share_plus`).
- **Gemini AI Coach (BYOK — Optional & Hardened):** Bring your own Google AI Studio key stored in encrypted **`flutter_secure_storage`** (with silent one-time migration from legacy preferences) and transmitted via the **`x-goog-api-key`** HTTP header (never in URL query parameters). Features **dynamic model discovery** (`GET /v1beta/models`), an in-Settings **Test** button with live diagnostics and a dynamic model picker dropdown, `25s` chat / `20s` test timeouts, automatic model fallback on `HTTP 503`/`429`/`404`/timeouts/empty responses, and `parts` parsing that omits internal `thought: true` blocks for thinking/preview models. Runs 100% offline when no key is set.
- **Photo Routine & Park Equipment Scanner (Offline OCR):** Snap a photo from Camera or Gallery (or paste text manually) of outdoor biosaludable park signs, gym machine boards, or printed workouts; powered by 100% offline **Google ML Kit Text Recognition** and a bilingual ES/EN synonym + fuzzy matcher (`PhotoRoutineScannerService`), FormLab detects the environment (`Park`/`Gym`/`Home`/`Pool`), separates cardio equipment into Cardio suggestions, respects Joint-Safe / Low-Impact mode, and lets you review/tweak exercises before saving a ready-to-train routine.
- **Periodization & Mesocycles:** Configure 4–6 week training blocks with an optional final **Deload Week** from the **Workout** tab or **Settings** (create, advance week, pause/resume, restart); during deload weeks, FormLab automatically scales back recommended loads (~12.5%) and trims working sets in active sessions to dissipate accumulated fatigue.
- **Ghost History, Body Recovery Map & Analytics:** Surface your last completed weight and reps inline as tappable ghost benchmarks, inspect an **interactive Front & Back Muscle Recovery Map** across 11 muscle groups (72–96 h RIR/RPE-weighted decay + morning check-in soreness penalty, tap any muscle for 7-day sets and low-impact exercise lookup), visualize weekly volume trends and muscle distribution via native `CustomPaint` charts, track per-exercise **estimated 1RM (Epley formula)** and automatic PR badges (strictly excluding `warmup` sets from effective volume, fatigue, 1RM, and PRs), and correlate sleep/readiness against lifted volume.
- **Body Composition Profile & MacroLab Biometric Sync (`v1.6`):** Go beyond raw BMI with `BodyCompositionClassifier` combining weight, height, optional **body fat %**, **training goal** (`fat_loss`, `recomposition`, `muscle_gain`, `maintenance`), **muscle base** (`beginner`, `intermediate`, `advanced`), or a self-assessed composition picker. Muscular high-BMI lifters are never falsely locked into low-impact mode, while high-body-fat / overweight beginners receive low-impact joint protection. Sync directly from **MacroLab** via backward-compatible JSON import or `formlab://profile?weight=...&height=...&bf=...&goal=...` deep link with newer-local-data confirmation and last-sync timestamp tracking.
- **Ecosystem Sync & Android 14+ Health Connect Biometrics:** Export structured daily training payloads (`"source": "formlab"`, `"schemaVersion": 1`) for **MacroLab** JSON import and `macrolab://sync?payload=...` interoperability, launch **ChefLab** directly via `cheflab://recipes` deep links with graceful clipboard fallback, and opt into real **Android Health Connect** sync (`HealthConnectReadinessService` via `health`, with `FlutterFragmentActivity` and Android 14+ `ViewPermissionUsageActivity` / `ACTION_SHOW_PERMISSIONS_RATIONALE` manifest support) to read **Sleep hours/stages**, **Resting Heart Rate (RHR)**, and **HRV (RMSSD)**—automatically pre-filling the morning check-in while degrading cleanly to manual check-in if unavailable or denied.
- **Readiness & Mobility:** Complete a 10-second morning check-in (sleep hours, quality, energy, stress, sore muscles, plus optional Health Connect RHR/HRV biometrics) to compute a 0–100 recovery traffic light (Optimal / Maintenance / Deload), paired with 5 guided postural micro-routines featuring step-by-step timers and midpoint side-switch cues.
- **Wear OS Companion Module & Native Kotlin Bridge (`wear_os/` — `v1.7.0`):** Lightweight standalone Flutter companion app for round Wear OS smartwatches (e.g., Galaxy Watch) with its own `pubspec.yaml` and Android/Wear OS scaffold (`wear_os/android/` sharing `applicationId = com.zonocapensis.formlab`). Both phone and watch implement the native Kotlin **Google Play Services Wear Data Layer API** bridge (`play-services-wearable` via `MethodChannel('com.zonocapensis.formlab/wear_sync')`, `WearSyncBridge`, `FormLabPhoneWearListenerService`, `WatchWearSyncBridge`, and `FormLabWatchWearListenerService`) to check connected nodes, push active sessions (`/formlab/active_workout`), and stream watch actions (`+1 set`, `next exercise`, `finish session` on `/formlab/watch_event`)—degrading cleanly to disconnected on phones without a watch or Play Services.

---

## Screenshots

> Screenshot captures are not yet committed to this repository. See [`docs/screenshots/README.md`](docs/screenshots/README.md) for the planned capture checklist.

<!--
| Home & Readiness | Active Session & Ghost History | Progress & 1RM Analytics |
| :---: | :---: | :---: |
| ![Home & Readiness](docs/screenshots/home.png) | ![Active Session](docs/screenshots/session.png) | ![Progress & Analytics](docs/screenshots/analytics.png) |
-->

---

## Architecture & Ecosystem Integration

FormLab follows a modular **feature-first** Flutter architecture (`lib/core/` + `lib/features/{today,workout,mobility,progress,settings}`) backed by an **offline-first SQLite** database (`sqflite`, schema v10) with strict schema migrations, automatic 100-exercise and mobility seeding, active session draft recovery, and custom exercise support. All core training, biomechanical equivalence, double progression, analytics, backup, and exercise substitution logic executes locally with zero external runtime dependencies.

```mermaid
flowchart LR
    FL["FormLab\n(Workouts · Cardio · Readiness)"]
    ML["MacroLab\n(Calories & Macros)"]
    CL["ChefLab\n(High-Protein Recipes)"]
    HC["Health Connect\n(Sleep · RHR · HRV · Android 14+)"]
    WO["Wear OS Companion\n(wear_os/ · Galaxy Watch)"]

    FL -- "JSON export (source: formlab, schemaVersion: 1)\n& macrolab://sync?payload=..." --> ML
    ML -- "Biometric profile JSON (v1.6)\n& formlab://profile?weight=...&bf=...&goal=..." --> FL
    FL -- "cheflab://recipes?filter=high_protein\n&post_workout=true&kcal_burned=..." --> CL
    HC -- "Opt-in biometrics\n(Sleep · RHR · HRV)" --> FL
    FL <-- "WearSyncPayload JSON\n(MethodChannel + Wear Data Layer API)" --> WO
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

FormLab runs **120+ automated unit and widget tests** (automatically verified on every push and pull request to `main` via [`.github/workflows/ci.yml`](.github/workflows/ci.yml) including `dart format`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`) covering:
- **Exercise Library 2.0 & Biomechanical Equivalences:** 100-exercise bilingual catalog integrity (all 36 legacy IDs preserved, all 4 environments, 7 equipment types incl. kettlebells, 9 patterns incl. low-impact cardio, ES/EN execution steps & common mistakes), `ExerciseEquivalenceService` movement-pattern + environment + equipment + low-impact ranking, `ExerciseDetailSheet` rendering, and in-routine swap workflows.
- **Stability, Migrations & Security:** Strict SQLite v1/v4→v10 migrations (skipping only `duplicate column name` and rethrowing real failures), active session SQLite draft auto-save/resume/discard, `flutter_secure_storage` Gemini key migration, and `x-goog-api-key` header transmission (verifying no key leaks into URL query params).
- **Backup, Custom Exercises & Units:** Transactional versioned (`backupVersion`) JSON backup/restore round-trip with rollback verification, newer check-in merge protection, Gemini API key exclusion, CSV export in `kg`/`lb`, custom exercise CRUD & catalog creation UI, reactive `kg`/`lb` formatting across active sessions, history, OCR scanner & charts, and `RestTimerController` notification scheduling callbacks.
- **Ecosystem & Biometrics:** MacroLab JSON export & bidirectional biometric profile sync contracts (`formlab://profile?...` + legacy JSON backward compatibility), `BodyCompositionClassifier` high-BMI muscular override, ChefLab deep link URI formatting, Health Connect biometrics sync & readiness adjustments, and `WearSyncPayload` contracts.
- **Training, AI & Analytics:** Dynamic Gemini model discovery (`listModels`), thinking-part (`thought: true`) parsing, `503`/timeout fallback & API key test button, 5-tab navigation, `ThemeMode.system` default, structured Settings submenu, SQLite persistence (`sqflite_common_ffi`, schema v9), barbell plate calculator, warmup analytics exclusion, double progression & RIR/RPE autoregulation, mesocycle deload adjustments, muscle fatigue recovery map, offline visual posture guides, photo OCR park/gym routine matching, aquatic pool exercises, routine generation, live swaps, readiness/mobility flows, Epley 1RM analytics, and live EN/ES locale switching.

```bash
# Generate localizations
flutter gen-l10n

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

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
