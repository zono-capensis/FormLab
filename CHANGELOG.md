# Changelog

All notable changes to **FormLab** are documented in this file.

## [1.8.5] - 2026-12-30

### Added
- **Android Home Screen Widget (`home_widget`, `FormLabHomeWidgetProvider`):** Added a native Android Kotlin `AppWidgetProvider` and compact dark-theme layout (`formlab_home_widget.xml` / `formlab_home_widget_info.xml`) displaying today's scheduled routine (or rest-day indicator), active program/mesocycle week, weekly sessions & streak progress, localized status badge (ES/EN), and a direct tap shortcut (`formlab://workout`) opening FormLab straight into the **Workout** tab.
- **Automatic Widget Synchronization (`HomeWidgetSyncService`):** Automatically syncs widget data on app startup, when finishing/saving a workout session, when activating a preset training program, and when switching the app language.

## [1.8.4] - 2026-12-30

### Added
- **Local Weekly Training Summary Builder (`WeeklyTrainingSummaryBuilder`):** Aggregates anonymized last-7-day SQLite metrics into a structured JSON summary: completed vs. planned strength sessions, total duration, streak, total & per-muscle volume (formatted in the user's selected `kg`/`lb` unit via `WeightUnitFormatter`), weekly e1RM personal records, stalled exercises detected by `ProgressionEngineService`, and readiness/sleep/muscle recovery averages—strictly omitting private photos, names, emails, personal notes, and API keys.
- **Structured Weekly Analysis in `GeminiCoachService`:** Added `generateWeeklyAnalysis(WeeklyTrainingSummary, locale: ...)` reusing the existing `flutter_secure_storage` BYOK key (`x-goog-api-key` header), configured Gemini model, fallback/timeout handling, and a 4-block structured prompt (**Week summary**, **Watch items & plateaus**, **Suggested adjustments**, and **Focus for next week**). Gemini only interprets local progression/recovery signals and never modifies routines or prescribes loads autonomously.
- **Progress Tab Integration & Local Cache (`WeeklyAiAnalysisCard`, `WeeklyAnalysisCacheRepository`):** Added the **"Weekly AI Analysis"** card in **Progress** with direct shortcut to **Settings → AI Coach** when no API key is configured, a **"View sent data"** privacy transparency modal showing the exact JSON payload, clear loading/error states, discreet medical disclaimer, and local caching of the latest analysis to avoid redundant token usage.

## [1.8.3] - 2026-12-30

### Added
- **Preset Training Programs (`PresetProgramCatalog`):** Added 4 structured multi-week programs with weekly split, target sets/reps, RIR ranges, rest intervals, and automatic deload weeks using exclusively real exercise IDs from FormLab's v1.8.0 catalog: **Full Body Foundations (3 days/week, 6 weeks)**, **Balanced Upper / Lower (4 days/week, 6 weeks)**, **Push / Pull / Legs High Volume (6 days/week, 6 weeks)**, and **Low-Impact Conditioning & Strength (3 days/week, 5 weeks)**.
- **Automatic Progression & Low-Impact Adaptation (`PresetProgramService`):** Added an interactive preview sheet (`PresetProgramsPage`) displaying progression rules, day-by-day exercises (tappable to inspect `ExerciseDetailSheet`), and optional automatic low-impact substitution via `ExerciseEquivalenceService` (pre-enabled when joint-safe mode or the MacroLab body profile recommends joint protection). Activating a program generates the local routine and configures the active SQLite `Mesocycle` for `ProgressionEngineService`.
- **Workout Tab Integration (`WorkoutPage`):** Added a clean **"Preset programs"** entry alongside routine management and a discreet active program/mesocycle badge (e.g., *"Week 2 of 6 · Balanced Upper / Lower"*).

## [1.8.2] - 2026-12-30

### Added
- **Hevy & Strong Offline CSV Workout Importer (`ExternalWorkoutImporter`):** Auto-detects **Hevy** and **Strong** CSV headers, groups rows into chronological workout sessions with ordered sets, maps set types (`warmup`, `normal`, `dropset`, `failure`), detects or overrides `kg` / `lb` weights (always persisted internally in `kg`), and parses CSVs off the UI thread via `compute`.
- **Smart Exercise Matching & Interactive Preview (`ExternalImportPreviewSheet`):** Matches external exercise names against FormLab's bilingual catalog using normalized accent/case-insensitive search and common Hevy/Strong aliases; unmatched exercises can be manually linked to existing catalog exercises or automatically created as custom exercises (`isCustom = true`).
- **Transactional Import & Duplicate Prevention:** Wraps the entire CSV import in a single atomic SQLite transaction to prevent partial imports on error and skips duplicate sessions (same start timestamp + workout title) when importing the same file twice.
- **Settings Integration:** Added **"Import from Hevy / Strong (CSV)"** under **Settings → Data & backups** using the native system file picker (`file_picker`).

## [1.8.1] - 2026-12-30

### Added
- **Offline Body Measurements (`body_measurements`, SQLite v11):** Added optional chronological tracking for weight (`kg`/`lb` via `WeightUnitFormatter`), body fat %, waist, chest, left/right arms, left/right thighs, hip, neck, and notes with a neutral, non-judgmental trend chart and history view inside the **Progress** tab.
- **Private Progress Photos (`progress_photos`, SQLite v11):** Added camera/gallery photo import copied exclusively into the app's private internal directory (`getApplicationDocumentsDirectory/private_progress_photos` with `.nomedia`), side-by-side date comparison by angle (`front`, `side`, `back`), and complete deletion (removing both the SQLite record and physical file).
- **Backup v2 Integration (`DataBackupService`):** Included `body_measurements` in full JSON export and atomic transactional restore (`backupVersion: 2`), keeping full backward compatibility with v1 backups and strictly excluding private photos (no base64 embedding), with a discreet local-only notice in Settings.

## [1.8.0] - 2026-12-30

### Added
- **Exercise Library 2.0 (100 Bilingual Exercises):** Expanded the built-in offline catalog from 36 to **100 exercises** balanced across **Gym**, **Home**, **Park/Calisthenics**, and **Pool/Aquatic** environments, adding **Kettlebell** equipment and **Low-Impact Cardio** movement patterns while preserving all 36 legacy exercise IDs for full backward compatibility.
- **Structured Technical Sheets (ES/EN):** Extended `Exercise` (SQLite schema v10) and `ExerciseDetailSheet` to display **primary & secondary muscles**, **difficulty level** (`beginner`, `intermediate`, `advanced`), **joint impact** (`low`, `medium`, `high`), **3–4 concise execution steps**, and **2–3 common mistakes to avoid** in both Spanish and English.
- **Smart Equivalence Engine (`ExerciseEquivalenceService`):** Replaced simple muscle-group swaps with biomechanical ranking that prioritizes matching **movement pattern + primary muscle**, filters by **environment**, **available equipment**, and **low-impact / body composition profile**, and displays concise localized rationale tags (e.g., *"Same pattern · Low joint impact"*).
- **Routine Editor & Detail Swap Support:** Added direct exercise swap buttons in `RoutineBuilderPage` and `RoutineDetailPage` alongside `ActiveWorkoutScreen`, with interactive environment and equipment filters inside `ExerciseSwapSheet`.

### Changed
- Bumped SQLite schema to **v10** (strict duplicate-column-only `ALTER TABLE` migrations preserving existing data and custom exercises) and updated app version to `1.8.0+9`.

## [1.7.1] - 2026-12-30

### Fixed
- **Android Rest Notifications & Privacy (`AndroidManifest.xml`, `build.gradle.kts`):** Registered `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` (`flutter_local_notifications`) so rest-timer alerts fire reliably with the screen locked, explicitly set `android:allowBackup="false"` to prevent uncontrolled cloud backup of health data and encrypted storage, and removed the template `applicationId` `TODO` comment.
- **Strict SQLite Migrations (`AppDatabase._onUpgrade`):** Replaced broad `try/catch` blocks around `ALTER TABLE` statements so only `duplicate column name` errors are skipped while any other migration failure is rethrown and rolled back cleanly.
- **Transactional & Versioned Backups (`DataBackupService`):** Wrapped JSON backup restoration inside a single atomic SQLite transaction, prevented older backup check-ins from overwriting newer local check-ins for the same date, and added an independent `backupVersion` root field validated on import.
- **Consistent `kg / lb` Formatting:** Updated recent workout history (`WorkoutPage`) and the offline OCR scanner (`PhotoScannerScreen`) to use `WeightUnitFormatter` and reactively display/parse weights in the user's selected unit (`kg` or `lb`).

### Added
- **Health & Safety Disclaimer (ES/EN):** Added a discreet medical disclaimer in **Settings** and the **AI Coach** modal clarifying that training, low-impact, and AI suggestions do not replace professional medical advice.
- **Migration & Backup Rollback Tests:** Added unit tests covering legacy SQLite v1/v4 schema upgrades, non-duplicate migration error rethrowing, `backupVersion` validation, check-in timestamp merge protection, and atomic rollback on mid-restore failure.

### Changed
- **Dependencies & CI:** Replaced `intl: any` with an explicit version constraint (`intl: ^0.20.0`), bumped app version to `1.7.1+8`, pinned Flutter `3.50.4` in `.github/workflows/ci.yml`, and added `dart format --output=none --set-exit-if-changed lib test` and `flutter build apk --debug` CI checks.

## [1.7.0] - 2026-12-22

### Added
- **Wear OS Companion & Native Kotlin Bridge (`wear_os/`):** Implemented the native Google Play Services Wear Data Layer API bridge (`MethodChannel('com.zonocapensis.formlab/wear_sync')`) on both phone and standalone Wear OS companion app to sync active workouts and handle watch events (`+1 set`, `next exercise`, `finish session`).
- **Local JSON & CSV Backup/Restore:** Full backup export (excluding Gemini API keys), validated merge restore, and Excel/Sheets-ready CSV export.
- **Custom Exercises, Rest Timer Notifications, Wakelock & `kg / lb` Support:** Added SQLite v9 custom exercises, background rest-timer notifications, optional screen wakelock during workouts, and reactive `kg / lb` unit support.
