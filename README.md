# FormLab 🏋️‍♂️🧠

An adaptive AI personal trainer built with **Flutter**. Designed to complete the personal health ecosystem alongside **Macrolab** (nutrition & macro tracking) and **ChefLab** (high-protein recipes).

## Key Features
- **Adaptive Routine Engine:** Smart offline workout generator (2–5 days), manual routine builder with drag-and-drop reordering, complementary exercise suggestions, and live in-session exercise swaps by equipment, fatigue, or joint-friendly tags.
- **Visual Technique Guides:** Built-in catalog of 30 essential exercises with a GIF/WebP-ready visual stage, numbered posture cues, common mistakes to avoid, and on-demand technique video links.
- **Active Workout Session & Cardio:** Ghost history (`Last: X kg × Y`), timestamp-resilient background rest timer, and a treadmill/cardio tracker with editable MET/ACSM calorie estimation.
- **Daily Readiness & Postural Mobility:** 10-second morning check-in, 0–100 recovery traffic light, and 5 guided postural micro-routines tailored for long desk/PC sessions.
- **Progress & Cross-Analytics:** Weekly volume bar charts (`CustomPaint`), muscle group distribution, per-exercise progression with **estimated 1RM (Epley formula)**, automatic PR tracking, and sleep/readiness vs. volume correlation.
- **Connected Ecosystem:** Structured daily JSON export for **Macrolab**, **Health Connect** readiness adapter (`minSdk 26`), and post-workout Deep Links to **ChefLab** with fallback prompt copying.
- **Bilingual Support (EN / ES):** Full English and Spanish localization (`flutter_localizations` + `intl`) with an instant **System / Español / English** selector in Settings persisted locally.

## Roadmap (8 Phases)
- [x] **Phase 1:** Foundation, Flutter feature-first architecture (4 tabs), Material 3 theme, and local SQLite database.
- [x] **Phase 2:** Exercise catalog, metadata tags, and visual posture guide bottom sheet.
- [x] **Phase 3:** Routine engine (manual routine builder and 100% offline workout generator).
- [x] **Phase 4:** Active workout session, ghost history, background-resilient rest timer, and cardio module.
- [x] **Phase 5:** Dynamic offline exercise swap, complementary suggestions, and optional Gemini AI Coach (BYOK).
- [x] **Phase 6:** Sleep tracking, daily readiness traffic light, and guided postural mobility micro-routines.
- [x] **Phase 7:** Progress charts, weekly volume, Epley 1RM/PR tracking, and sleep vs. performance analytics.
- [x] **Phase 8:** Ecosystem integration with Macrolab & ChefLab and Android release APK build.

## Project Architecture (Feature-First)
Configured with Android `applicationId`: `com.zonocapensis.formlab`, app label `FormLab`, `version: 1.0.0+1`, and Android `minSdk 26` (Health Connect ready).

```text
assets/
└── icon/
    ├── app_icon.png                         # 1024x1024 full-bleed FormLab dumbbell icon (#0B0F14 + teal/sky)
    └── app_icon_foreground.png              # 1024x1024 transparent foreground for Android Adaptive Icons

lib/
├── main.dart                                # App entrypoint, theme & locale bootstrap
├── app.dart                                 # Root MaterialApp (Material 3 dark/light + EN/ES l10n)
├── l10n/
│   ├── app_en.arb                           # English localization catalog (template)
│   ├── app_es.arb                           # Spanish localization catalog
│   └── app_localizations*.dart              # Generated Flutter AppLocalizations delegates
├── core/
│   ├── ai/
│   │   ├── ai_settings_repository.dart      # Local BYOK Gemini API key storage
│   │   └── gemini_coach_service.dart        # Lightweight Gemini REST HTTP client with offline fallback
│   ├── database/
│   │   ├── app_database.dart                # Offline-first SQLite layer (v5, migrations & auto-seeds)
│   │   ├── database_tables.dart             # Schema v5: preferences, check-ins, exercises, routines, sessions, cardio & mobility
│   │   └── models/
│   │       └── daily_checkin.dart           # DailyCheckin model & ReadinessLevel enum
│   ├── ecosystem/
│   │   ├── ecosystem_sync_service.dart      # Macrolab JSON exporter, ChefLab Deep Links & Health Connect pref
│   │   ├── health_connect_adapter.dart      # Health Connect adapter interface (minSdk 26 ready)
│   │   └── cheflab_launcher_helper.dart      # Deep Link launcher with fallback prompt SnackBar
│   ├── l10n/
│   │   ├── locale_controller.dart           # Reactive locale state persisted via shared_preferences
│   │   └── l10n_extensions.dart             # BuildContext.l10n & localized domain enum labels
│   ├── router/
│   │   ├── app_routes.dart                  # Central routes (/, /settings, /workout/*, /mobility/player)
│   │   └── main_shell.dart                  # Root Scaffold with AppBar, IndexedStack & 4-tab NavigationBar
│   ├── theme/
│   │   ├── app_colors.dart                  # Clean technical/athletic palette & semantic readiness colors
│   │   ├── app_theme.dart                   # Material 3 dark & light themes
│   │   └── theme_controller.dart            # Persistent theme controller backed by SQLite
│   └── widgets/
│       └── section_card.dart                # Shared technical UI cards & status pills
└── features/
    ├── today/                               # Today tab: Readiness traffic light, 10s check-in, daily shortcuts & ChefLab
    ├── workout/                             # Workout tab: Active session, cardio, routines, swap, AI Coach & catalog
    ├── mobility/                            # Mobility tab: 5 guided postural micro-routines & daily reminder
    ├── progress/                            # Progress tab: KPIs, CustomPaint volume/1RM charts, PRs & sleep analytics
    └── settings/                            # Settings: Theme, Language (EN/ES), Gemini BYOK, Ecosystem & SQLite status
```

## App Icon & Branding
- **Visual identity:** Minimalist tilted dumbbell matching FormLab's dark technical palette (`#0B0F14` background, `#2DD4BF` teal, and `#38BDF8` sky accents) aligned with the **Macrolab** and **ChefLab** ecosystem.
- **Source assets (`1024×1024`):** Stored in `assets/icon/app_icon.png` (legacy/full-bleed icon) and `assets/icon/app_icon_foreground.png` (transparent adaptive foreground).
- **Android Adaptive Icons (`flutter_launcher_icons`):** Configured in `pubspec.yaml` with `adaptive_icon_background: "#0B0F14"`, `adaptive_icon_foreground`, and `min_sdk_android: 26` to generate all `mipmap-*`, `drawable-*`, `mipmap-anydpi-v26/ic_launcher.xml`, and `values/colors.xml` resources without white edges or clipping. To regenerate icons after editing assets:
  ```bash
  dart run flutter_launcher_icons
  ```

## Localization (EN / ES)
- Configured with `flutter_localizations`, `intl`, `generate: true` in `pubspec.yaml`, and `l10n.yaml` in the project root.
- **Supported locales:** `en` (English) and `es` (Español).
- **Live language switching:** Open **Settings → Language** and choose **System**, **Español**, or **English**. The selection is saved via `shared_preferences` and applied immediately across the entire app without restarting.

## Connected Ecosystem (Macrolab + ChefLab)

### 1. Exporting Daily Data to Macrolab (JSON + Health Connect Readiness)
From **Settings → Ecosystem (Macrolab & ChefLab)**, you can toggle the **Health Connect readiness** preference (`HealthConnectAdapter` interface ready on `minSdk 26` without forcing premature native permissions) and export today's training summary as structured JSON with **Export today's summary (JSON)**.

Exported JSON schema (`MacrolabDailyExport`):
```json
{
  "source": "formlab",
  "schemaVersion": 1,
  "fecha": "2026-12-18",
  "tipoEntreno": "fuerza_y_cardio",
  "duracionMinutos": 70,
  "volumenKg": 3250.5,
  "caloriasEstimadas": 430,
  "readinessScore": 88
}
```
Possible `tipoEntreno` values: `fuerza`, `cardio`, `fuerza_y_cardio`, `movilidad`, or `descanso`.

### 2. Post-Workout Deep Link to ChefLab
Available directly in the **post-workout summary dialog** (`ActiveWorkoutScreen`), in the **Today** tab quick card, and in **Settings**:

- **Deep Link scheme:**
  ```text
  cheflab://recipes?filter=high_protein&post_workout=true&kcal_burned=350&workout_type=fuerza
  ```
- **Android package visibility (`AndroidManifest.xml`):** `<queries>` entries are declared for `cheflab://`, `macrolab://`, and `https://`.
- **Graceful fallback:** If ChefLab is not installed on the device, FormLab displays a clean `SnackBar` with a **Copy prompt** action that copies a tailored prompt to the clipboard:
  > `High-protein post-workout recipe (~350 kcal burned)` *(localized to the active language)*

## Core Technical Modules
- **Exercise Catalog & Technique:** SQLite table `exercises` (30 pre-seeded exercises), search & `FilterChip` filtering, and the draggable `ExerciseDetailSheet`.
- **Offline Routine Engine:** SQLite tables `routines` and `routine_exercises`, pure-Dart `RoutineGeneratorService` (Full Body for 2–3 days, Upper/Lower for 4 days, PPL + Upper/Lower for 5 days), and `RoutineBuilderPage`.
- **Active Workout & Cardio:** SQLite tables `workout_sessions`, `workout_sets`, and `cardio_sessions`; ghost values (`getLastCompletedSetsForExercise`); timestamp-based `RestTimerController` synced on `AppLifecycleState.resumed`; and MET/ACSM `CardioCalorieEstimator`.
- **Dynamic Adaptation & Optional Gemini AI:** Pure offline `ExerciseAdaptationService` (live swap for unavailable equipment, lower fatigue, or joint-friendly tags + complementary finishers) paired with `GeminiCoachService` (lightweight REST HTTP with BYOK key in Settings and 100% offline fallback).
- **Readiness & Postural Mobility:** Weighted 0–100 `ReadinessCalculatorService` (🟢 75–100 Push, 🟡 50–74 Maintain, 🔴 <50 Deload/Recovery), 5 seeded mobility micro-routines (`mobility_seed.dart`), and `MobilityPlayerScreen` with `sideAware` midpoint cues.
- **Progress & Cross-Analytics:** Pure-Dart `ProgressAnalyticsService` computing weekly volume, muscle distribution, **Epley 1RM (`weight × (1 + reps / 30)`)**, automatic PRs, activity streaks, and sleep/readiness vs. volume correlation using native `CustomPaint` charts.

## Dependencies
- **`flutter_localizations`** & **`intl`**: Official Flutter i18n and localization code generation (EN / ES).
- **`material_ui`**: Material 3 UI components (Flutter 3.50+).
- **`sqflite`** & **`path`**: Local offline-first SQLite storage (schema v5).
- **`url_launcher`**: Deep Links to `cheflab://` and on-demand external technique video links (`https://`).
- **`http`**: Lightweight HTTP client for optional Gemini REST API calls (BYOK).
- **`shared_preferences`**: Local persistence for language preference and optional BYOK Gemini API key.
- **`sqflite_common_ffi`** *(dev)*: In-memory SQLite unit testing.
- **`flutter_launcher_icons`** *(dev)*: Generates Android legacy mipmaps and Adaptive Icon resources from `assets/icon/`.

## Automated Tests
FormLab includes **48 automated unit & widget tests** covering the ecosystem integration contracts, SQLite persistence, routine engine, active workout session, cardio/rest timer, readiness/mobility, progress analytics, and EN/ES localization:

- **Ecosystem integration contracts** (`test/core/ecosystem/ecosystem_contract_test.dart`, `ecosystem_sync_test.dart`): validates that the **Macrolab** daily JSON export always emits `"source": "formlab"`, `"schemaVersion": 1`, and the expected training structure (`fecha`, `tipoEntreno`, `duracionMinutos`, `volumenKg`, `caloriasEstimadas`, `readinessScore`), and verifies **ChefLab** Deep Link URI formatting (`cheflab://recipes?...`) plus fallback prompt handling.
- **Database & repository persistence** (`test/core/database/app_database_test.dart`, `test/features/workout/routine_and_workout_repository_test.dart`): verifies SQLite schema seeding, routine CRUD (`RoutineRepository`), workout session persistence, and ghost-set history (`WorkoutSessionRepository`) using in-memory `sqflite_common_ffi`.
- **Feature & UI flows**: routine generation, live exercise swap, cardio calorie estimator, readiness traffic light, mobility player, Epley 1RM analytics, and live EN/ES locale switching.

Run the full test suite and static analysis:
```bash
flutter analyze
flutter test
```

## Getting Started & Building the Release APK
Prerequisites: **Flutter SDK** (`>= 3.50`, Dart `^3.14.3`) and **Android SDK** (`minSdk 26`).

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate localization delegates (EN / ES)
flutter gen-l10n

# 3. Run on an Android device or emulator
flutter run

# 4. Run static analysis and test suite
flutter analyze
flutter test

# 5. Build debug APK
flutter build apk --debug

# 6. Build Android release APK (sideloading) or App Bundle (Google Play)
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

### Android Release Signing (`key.properties`)
`android/app/build.gradle.kts` automatically loads release signing credentials from `android/key.properties` when present, and safely falls back to `debug` signing for local builds if the file does not exist (never commit `android/key.properties`, `*.jks`, or `*.keystore` to Git).

1. Generate an upload keystore using `keytool`:
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copy the template and fill in your credentials:
   ```bash
   cp android/key.properties.example android/key.properties
   ```
   Edit `android/key.properties` with your `storePassword`, `keyPassword`, `keyAlias` (e.g. `upload`), and `storeFile` (e.g. `../upload-keystore.jks`, resolved relative to `android/app/`).
3. Build signed release artifacts:
   ```bash
   flutter build appbundle --release
   flutter build apk --release
   ```

## Git Workflow
- Each phase or feature is developed on its own branch (`fase/01-base-arquitectura` … `fase/08-ecosistema-release`, `feat/i18n-en-es-readme`, `chore/rename-chefia-to-cheflab`, `feat/app-icon`, `test/integration-contracts`, `chore/release-signing-setup`).
- Every feature branch is verified with `flutter analyze`, `flutter test`, and APK compilation before merging into `main`.
