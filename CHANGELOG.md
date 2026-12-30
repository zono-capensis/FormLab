# Changelog

All notable changes to **FormLab** are documented in this file.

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
