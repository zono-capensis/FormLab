# Ecosystem Sync (MacroLab & ChefLab)

**FormLab** uses simple, offline-friendly data contracts and Android deep links to exchange daily training context with **MacroLab** and **ChefLab** without requiring a cloud backend.

---

## 1. MacroLab Daily JSON Contract

FormLab aggregates all strength sessions, cardio sessions, mobility completions, and the morning readiness check-in recorded for a given calendar day (`YYYY-MM-DD`) via `EcosystemSyncService.buildDailyExport()`.

Every exported payload strictly includes `"source": "formlab"` and `"schemaVersion": 1` so downstream importers can validate origin and schema compatibility safely.

### Example JSON Payload
```json
{
  "source": "formlab",
  "schemaVersion": 1,
  "fecha": "2026-12-20",
  "tipoEntreno": "fuerza_y_cardio",
  "duracionMinutos": 60,
  "volumenKg": 2500.3,
  "caloriasEstimadas": 425,
  "readinessScore": 84
}
```

### Field Reference

| Field | Type | Description |
| :--- | :--- | :--- |
| `source` | `string` | Always `"formlab"`. Identifies the originating ecosystem app. |
| `schemaVersion` | `integer` | Always `1`. Increment only on breaking schema changes. |
| `fecha` | `string` | Local calendar date in ISO-8601 format (`YYYY-MM-DD`). |
| `tipoEntreno` | `string` | Daily training classification: `fuerza`, `cardio`, `fuerza_y_cardio`, `movilidad`, or `descanso`. |
| `duracionMinutos` | `integer` | Combined duration (minutes) across strength, cardio, and mobility logged that day. |
| `volumenKg` | `number` | Total lifted strength volume (`weightKg × reps`), rounded to 1 decimal place. |
| `caloriasEstimadas` | `integer` | Combined estimated active calories burned from strength and cardio sessions. |
| `readinessScore` | `integer \| null` | Daily 0–100 readiness score from the morning check-in, or `null` if no check-in was logged that day. |

### Transport: Clipboard Export & `macrolab://sync?payload=...`

- **Direct JSON Export (built-in):** From **Settings → Ecosystem (MacroLab & ChefLab) → Export today's summary (JSON)**, FormLab previews the formatted JSON and copies it to the clipboard for quick import into MacroLab.
- **Deep Link Interoperability (`macrolab://sync?payload=...`):** FormLab declares `<data android:scheme="macrolab"/>` in `android/app/src/main/AndroidManifest.xml` so Android package visibility is pre-configured for URI handoff. When passing the JSON contract via deep link to MacroLab, URL-encode the serialized payload into the `payload` query parameter:
  ```text
  macrolab://sync?payload=%7B%22source%22%3A%22formlab%22%2C%22schemaVersion%22%3A1%2C%22fecha%22%3A%222026-12-20%22%2C%22tipoEntreno%22%3A%22fuerza_y_cardio%22%2C%22duracionMinutos%22%3A60%2C%22volumenKg%22%3A2500.3%2C%22caloriasEstimadas%22%3A425%2C%22readinessScore%22%3A84%7D
  ```
- **Health Connect Readiness:** Settings also includes a toggle backed by `HealthConnectAdapter` (`minSdk 26` ready) to prepare for native Android Health Connect calorie sync without requesting premature permissions.

---

## 2. ChefLab Post-Workout Deep Link

From the **post-workout summary dialog**, the **Today** tab quick card, or **Settings**, FormLab constructs and launches a deep link directly into **ChefLab** to find high-protein recovery meals matched to your estimated calorie burn.

### URI Format
```text
cheflab://recipes?filter=high_protein&post_workout=true&kcal_burned=350&workout_type=fuerza
```

### Query Parameters

| Parameter | Required | Notes |
| :--- | :---: | :--- |
| `filter` | Yes | Always `high_protein`. |
| `post_workout` | Yes | Always `true`. |
| `kcal_burned` | Yes | Estimated session/daily active calories (defaults safely to `350` if `<= 0`). |
| `workout_type` | Optional | Trimmed training type (e.g., `fuerza`, `fuerza_y_cardio`); omitted when empty. |

### Android Visibility & Graceful Fallback
- `android/app/src/main/AndroidManifest.xml` declares `<queries>` entries for `cheflab://`, `macrolab://`, and `https://`.
- If **ChefLab** is not installed on the device (or does not handle the intent), FormLab shows a floating `SnackBar` with a **Copy prompt** action that copies a localized post-workout prompt to the clipboard:
  > `High-protein post-workout recipe (~350 kcal burned)`

---

## 3. Contract Verification

Both the MacroLab JSON contract and the ChefLab URI builder are guarded by automated unit tests in:
- `test/core/ecosystem/ecosystem_contract_test.dart`
- `test/core/ecosystem/ecosystem_sync_test.dart`

Run them locally at any time with:
```bash
flutter test test/core/ecosystem/
```
