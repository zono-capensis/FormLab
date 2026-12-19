# FormLab 🏋️‍♂️🧠

Entrenador personal adaptativo con IA en **Flutter**. Diseñado para cerrar el ecosistema de salud junto a **Macrolab** (nutrición y macros) y **ChefIA** (recetas altas en proteína).

## Características implementadas
- **Motor de rutinas adaptativas:** Generador offline inteligente (2–5 días), constructor manual con reordenamiento, sugerencias de complementarios y reemplazo dinámico en vivo por equipo, fatiga o cuidado articular.
- **Guías visuales de técnica:** Catálogo de 30 ejercicios esenciales en español con zona preparada para GIF/WebP, *cues* posturales numerados, error común a evitar y video bajo demanda.
- **Sesión activa y cardio:** Historial fantasma (`Últ: X kg × Y`), temporizador de descanso resiliente por timestamp en segundo plano y módulo de caminadora/cardio con estimación MET/ACSM.
- **Readiness y movilidad:** Check-in diario de 10 segundos, semáforo de recuperación 0–100 y 5 micro-rutinas posturales guiadas paso a paso para sesiones largas frente al PC.
- **Progreso y analíticas:** Volumen semanal (`CustomPaint`), distribución muscular, progresión por ejercicio con **1RM estimado (Epley)**, PRs automáticos y correlación sueño/readiness vs. volumen.
- **Ecosistema conectado:** Exportación diaria en JSON estructurado hacia **Macrolab**, adaptador preparado para **Health Connect** (`minSdk 26`) y sugerencias post-entreno vía Deep Link a **ChefIA**.

## Hoja de ruta (8 Fases)
- [x] **Fase 1:** Base, arquitectura Flutter (4 pestañas) y almacenamiento local.
- [x] **Fase 2:** Catálogo de ejercicios, etiquetas y panel visual de postura.
- [x] **Fase 3:** Motor de rutinas (constructor manual y generador offline).
- [x] **Fase 4:** Sesión activa, temporizador en segundo plano y cardio.
- [x] **Fase 5:** Adaptación inteligente, reemplazo en vivo e integración IA (Gemini).
- [x] **Fase 6:** Sueño, *readiness* diario y micro-rutinas de movilidad.
- [x] **Fase 7:** Progreso, sobrecarga progresiva y analíticas cruzadas.
- [x] **Fase 8:** Integración con Macrolab/ChefIA y build de release APK.

## Arquitectura y estructura de carpetas (Feature-First)
Proyecto Flutter configurado con `applicationId`: `com.zonocapensis.formlab`, nombre visible `FormLab`, `version: 1.0.0+1` y Android `minSdk 26`.

```text
lib/
├── main.dart                                # Punto de entrada e inicialización de tema y BD local
├── app.dart                                 # Widget raíz MaterialApp (Material 3 oscuro/claro)
├── core/
│   ├── ai/
│   │   ├── ai_settings_repository.dart      # Persistencia local de Gemini API Key (BYOK)
│   │   └── gemini_coach_service.dart        # Cliente REST HTTP ligero de Gemini con fallback offline total
│   ├── database/
│   │   ├── app_database.dart                # Capa SQLite offline-first (v5, migraciones y seeds automáticos)
│   │   ├── database_tables.dart             # Esquema v5: preferencias, check-ins, ejercicios, rutinas, sesiones, cardio y movilidad
│   │   └── models/
│   │       └── daily_checkin.dart           # Modelo DailyCheckin y enum ReadinessLevel
│   ├── ecosystem/
│   │   ├── ecosystem_sync_service.dart      # Exportador JSON para Macrolab, Deep Links a ChefIA y pref. Health Connect
│   │   ├── health_connect_adapter.dart      # Interfaz/adaptador preparado para Health Connect (minSdk 26)
│   │   └── chefia_launcher_helper.dart      # Lanzador Deep Link con SnackBar y copia de prompt de respaldo
│   ├── router/
│   │   ├── app_routes.dart                  # Rutas principales (/, /settings, /workout/*, /mobility/player)
│   │   └── main_shell.dart                  # Scaffold principal con AppBar, IndexedStack y NavigationBar
│   ├── theme/
│   │   ├── app_colors.dart                  # Paleta técnica/deportiva y colores semánticos de readiness
│   │   ├── app_theme.dart                   # Temas Material 3 claro y oscuro
│   │   └── theme_controller.dart            # Persistencia del tema en user_preferences
│   └── widgets/
│       └── section_card.dart                # Componentes base reutilizables (SectionCard, StatusPill, etc.)
└── features/
    ├── today/                               # Pestaña Hoy: Readiness, Check-in, accesos rápidos y ChefIA
    ├── workout/                             # Pestaña Entreno: Sesiones activas, Cardio, Rutinas, Adaptación y Catálogo
    ├── mobility/                            # Pestaña Movilidad: 5 micro-rutinas posturales guiadas y recordatorio
    ├── progress/                            # Pestaña Progreso: KPIs, gráficas CustomPaint (volumen/1RM), PRs y sueño
    └── settings/                            # Ajustes: Tema, Gemini BYOK, Recordatorio, Ecosistema y SQLite
```

## Integración del Ecosistema (Macrolab + ChefIA — Fase 8)

### 1. Exportación hacia Macrolab (JSON + Health Connect)
Desde **Ajustes → Ecosistema (Macrolab & ChefIA)** se puede activar la preparación de **Health Connect** (adaptador `HealthConnectAdapter` listo sobre `minSdk 26` sin forzar permisos nativos prematuros) y exportar el resumen del día con el botón **Exportar resumen de hoy (JSON)** (copiable al portapapeles).

Esquema JSON exportado (`MacrolabDailyExport`):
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
Valores de `tipoEntreno`: `fuerza`, `cardio`, `fuerza_y_cardio`, `movilidad` o `descanso`.

### 2. Deep Link post-entreno hacia ChefIA
Disponible desde el **resumen final al terminar un entrenamiento** (`ActiveWorkoutScreen`), desde la tarjeta rápida en la pestaña **Hoy** y desde **Ajustes**:

- **Esquema de Deep Link:**
  ```text
  chefia://recipes?filter=high_protein&post_workout=true&kcal_burned=350&workout_type=fuerza
  ```
- **Visibilidad en Android (`AndroidManifest.xml`):** Declarados los `<queries>` para `chefia://`, `macrolab://` y `https://`.
- **Respaldo sin ChefIA instalado:** Si el sistema no resuelve el esquema `chefia://`, se muestra un `SnackBar` con el botón **Copiar prompt** que copia al portapapeles:
  > `Receta alta en proteína para post-entreno (~350 kcal quemadas)`

## Resumen de fases técnicas (2–7)
- **Fase 2 (Catálogo):** Tabla `exercises` (30 ejercicios en español), filtros `FilterChip` y `ExerciseDetailSheet`.
- **Fase 3 (Rutinas):** Tablas `routines` y `routine_exercises`, `RoutineGeneratorService` (2–5 días) y `RoutineBuilderPage`.
- **Fase 4 (Sesión y cardio):** Tablas `workout_sessions`, `workout_sets` y `cardio_sessions`, historial fantasma, `RestTimerController` basado en timestamp exacto y `CardioCalorieEstimator` (MET/ACSM).
- **Fase 5 (Adaptación e IA):** `ExerciseAdaptationService` (reemplazo offline y complementarios) y `GeminiCoachService` (REST HTTP BYOK con fallback offline total).
- **Fase 6 (Readiness y movilidad):** Esquema v5 (`daily_checkins` extendido + tablas `mobility_*`), `ReadinessCalculatorService` (0–100), 5 micro-rutinas posturales y `MobilityPlayerScreen`.
- **Fase 7 (Analíticas):** `ProgressAnalyticsService` (volumen semanal, distribución muscular, 1RM Epley `peso × (1 + reps / 30)`, PRs automáticos, racha y correlación sueño/readiness vs. volumen) con gráficas nativas `CustomPaint`.

## Paquetes utilizados
- **`material_ui`**: Interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*, esquema v5).
- **`path`**: Construcción segura de rutas locales para SQLite.
- **`url_launcher`**: Deep Links hacia `chefia://` y apertura bajo demanda de videos de técnica (`https://`).
- **`http`**: Cliente HTTP ligero para llamadas REST opcionales a Gemini API (BYOK).
- **`shared_preferences`**: Almacenamiento local de la API Key personal de Gemini.
- **`sqflite_common_ffi`** *(dev)*: Pruebas unitarias en memoria sobre SQLite.

## Cómo ejecutar y compilar el Release APK
Requisitos: **Flutter SDK** (`>= 3.50`, Dart `^3.14.3`) y **Android SDK** (`minSdk 26`).

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Ejecutar en dispositivo o emulador Android
flutter run

# 3. Análisis estático y suite completa de pruebas
flutter analyze
flutter test

# 4. Compilar APK de depuración
flutter build apk --debug

# 5. Compilar Release APK listo para instalación en Android
flutter build apk --release
# Salida: build/app/outputs/flutter-apk/app-release.apk
```

> **Nota de firma para distribución en Play Store:** El build release actual usa la firma de depuración configurada por defecto para pruebas locales directas del APK. Para publicación en Google Play, agrega tu `key.properties` y `signingConfigs.release` en `android/app/build.gradle.kts` (sin versionar el keystore en Git).

## Flujo de trabajo Git
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura` … `fase/08-ecosistema-release`).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
