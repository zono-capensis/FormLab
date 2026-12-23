# FormLab Wear OS Companion (`wear_os/`)

Standalone, lightweight Flutter companion module designed for round Wear OS smartwatches (e.g. Samsung Galaxy Watch / Pixel Watch) so the main phone APK stays lean.

## Capabilities
- **Round-screen-safe UI:** Circular viewport layout with high-contrast dark theme (`#0B0F14` + `#2DD4BF` FormLab teal).
- **One-tap `+1 Set` logging:** Shows the active exercise name, load/rep target, and completed set counter with haptic feedback (`HapticFeedback.mediumImpact`).
- **Rest Timer on Wrist:** Automatically starts on set completion with `HapticFeedback.heavyImpact` completion buzz and quick `-15s` / `+15s` / `Skip` actions.
- **Session Navigation:** Move to the next exercise or finish the workout and emit the updated `WearSyncPayload` JSON back to the phone.

## Phone ↔ Watch Sync Contract (`WearSyncPayload`)
Both the phone app (`lib/core/ecosystem/wear_os_sync_service.dart`) and the watch app (`wear_os/lib/models/wear_sync_payload.dart`) share the `schemaVersion: 1` JSON contract over `MethodChannel('com.zonocapensis.formlab/wear_sync')` backed by Android's **Wear Data Layer API** (`/formlab/active_workout` and `/formlab/completed_set`):

```json
{
  "source": "formlab",
  "schemaVersion": 1,
  "sessionTitle": "Upper Body A",
  "currentExerciseIndex": 0,
  "isFinished": false,
  "updatedAt": "2026-12-22T23:55:00.000Z",
  "exercises": [
    {
      "exerciseId": "barbell_bench_press",
      "name": "Barbell Bench Press",
      "targetSets": 4,
      "completedSets": 2,
      "targetReps": "8-10",
      "weightKg": 62.5,
      "restSeconds": 90
    }
  ]
}
```

## Running on a Wear OS Emulator or Watch
```bash
cd wear_os
flutter pub get
flutter run
```
