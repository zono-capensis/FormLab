# FormLab 🏋️‍♂️🧠

Entrenador personal adaptativo con IA en **Flutter**. Diseñado para cerrar el ecosistema de salud junto a **Macrolab** (nutrición y macros) y **ChefIA** (recetas altas en proteína).

## Características planeadas
- **Motor de rutinas adaptativas:** Generación desde cero, sugerencias de complementarios y reemplazo dinámico en vivo por equipo disponible o fatiga.
- **Guías visuales de técnica:** Animaciones ligeras (GIF/WebP), *cues* posturales y video bajo demanda.
- **Sesión activa y cardio:** Historial fantasma, temporizador de descanso en segundo plano y módulo de caminadora.
- **Readiness y movilidad:** Check-in diario de sueño/energía y micro-rutinas posturales para sesiones largas frente al PC.
- **Ecosistema conectado:** Integración de gasto calórico con **Macrolab** y sugerencias post-entreno vía Deep Link a **ChefIA**.

## Hoja de ruta (8 Fases)
- [x] **Fase 1:** Base, arquitectura Flutter (4 pestañas) y almacenamiento local.
- [x] **Fase 2:** Catálogo de ejercicios, etiquetas y panel visual de postura.
- [x] **Fase 3:** Motor de rutinas (constructor manual y generador offline).
- [x] **Fase 4:** Sesión activa, temporizador en segundo plano y cardio.
- [x] **Fase 5:** Adaptación inteligente, reemplazo en vivo e integración IA (Gemini).
- [x] **Fase 6:** Sueño, *readiness* diario y micro-rutinas de movilidad.
- [ ] **Fase 7:** Progreso, sobrecarga progresiva y analíticas cruzadas.
- [ ] **Fase 8:** Integración con Macrolab/ChefIA y build de release APK.

## Arquitectura y estructura de carpetas (Feature-First)
Proyecto Flutter configurado con paquete `com.zonocapensis.formlab` y Android `minSdk 26` (preparado para futura integración con Health Connect).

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
│   │       └── daily_checkin.dart           # Modelo DailyCheckin (sueño, estrés, agujetas, score 0-100) y ReadinessLevel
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
    ├── today/                               # Pestaña Hoy: Dashboard de Readiness, Check-in y accesos directos
    │   ├── domain/
    │   │   └── readiness_calculator_service.dart # Algoritmo puro Dart del semáforo de recuperación (0-100)
    │   ├── data/
    │   │   └── daily_checkin_repository.dart # Persistencia offline-first del check-in diario
    │   └── presentation/
    │       ├── today_page.dart              # Dashboard vivo con readiness, check-in y accesos a rutina/movilidad
    │       └── widgets/
    │           ├── checkin_modal_sheet.dart # Modal rápido de 10s (sueño, calidad, energía, estrés y molestias)
    │           ├── morning_checkin_card.dart
    │           └── readiness_card.dart
    ├── workout/                             # Pestaña Entreno: Sesiones activas, Cardio, Rutinas, Adaptación y Catálogo
    │   ├── domain/
    │   │   ├── exercise.dart
    │   │   ├── exercise_adaptation_service.dart
    │   │   ├── routine.dart
    │   │   ├── routine_generator_service.dart
    │   │   ├── workout_session.dart
    │   │   ├── cardio_session.dart
    │   │   └── rest_timer_controller.dart
    │   ├── data/
    │   │   ├── exercise_seed.dart
    │   │   ├── exercise_repository.dart
    │   │   ├── routine_repository.dart
    │   │   ├── workout_session_repository.dart
    │   │   └── cardio_repository.dart
    │   └── presentation/
    │       ├── workout_page.dart
    │       ├── active_workout_screen.dart
    │       ├── cardio_page.dart
    │       ├── routine_generator_page.dart
    │       ├── routine_builder_page.dart
    │       ├── routine_detail_page.dart
    │       ├── exercise_catalog_page.dart
    │       └── widgets/
    │           ├── exercise_card.dart
    │           ├── exercise_detail_sheet.dart
    │           ├── exercise_picker_sheet.dart
    │           ├── exercise_swap_sheet.dart
    │           ├── complementary_suggestions_card.dart
    │           ├── ai_coach_sheet.dart
    │           ├── routine_exercise_tile.dart
    │           └── rest_timer_banner.dart
    ├── mobility/                            # Pestaña Movilidad: Micro-rutinas posturales guiadas
    │   ├── domain/
    │   │   └── mobility_routine.dart        # Modelos MobilityRoutine, MobilityStep, MobilityLog y MobilityCategory
    │   ├── data/
    │   │   ├── mobility_seed.dart           # Seed inicial con 5 micro-rutinas (5–8 min) en español
    │   │   └── mobility_repository.dart     # Consultas, registro de sesiones y recordatorio diario opcional
    │   └── presentation/
    │       ├── mobility_page.dart           # Filtros por categoría, recordatorio y lanzamiento de sesiones
    │       └── mobility_player_screen.dart  # Reproductor guiado con progreso circular/lineal, sideAware y +15s
    ├── progress/                            # Pestaña Progreso (gráficas de volumen y sueño)
    │   └── presentation/
    │       └── progress_page.dart
    └── settings/                            # Ajustes (tema, Gemini API Key BYOK, recordatorio movilidad y SQLite)
        └── presentation/
            └── settings_page.dart
```

## Resumen de módulos implementados
- **Fase 2 (Catálogo y técnica):** Tabla `exercises` (30 ejercicios esenciales en español), filtros por músculo/equipo y panel visual deslizable `ExerciseDetailSheet`.
- **Fase 3 (Motor de rutinas):** Tablas `routines` y `routine_exercises`, generador offline (`RoutineGeneratorService` con splits 2–5 días) y constructor manual con reordenamiento.
- **Fase 4 (Sesión activa y cardio):** Tablas `workout_sessions`, `workout_sets` y `cardio_sessions`, historial fantasma (`Últ: X kg × Y`), temporizador de descanso resiliente por timestamp (`RestTimerController`) y módulo de cardio/caminadora con estimación MET/ACSM.
- **Fase 5 (Adaptación e IA opcional):** Reemplazo en vivo 100% offline (`ExerciseAdaptationService` + `ExerciseSwapSheet`), sugerencias de complementarios (`ComplementarySuggestionsCard`) y Coach IA opcional con Gemini REST API BYOK (`GeminiCoachService` configurable desde **Ajustes**).

## Sueño, Readiness Diario y Movilidad Postural (Fase 6)
- **Esquema SQLite v5 (`daily_checkins`, `mobility_routines`, `mobility_steps`, `mobility_logs`):**
  - `daily_checkins` extendida (migración `v4 → v5`) con `sleep_hours`, `sleep_quality` (1–5), `energy_level` (1–5), `stress_level` (1–5), `sore_muscles` (lista JSON), `readiness_score` (0–100), `readiness_status` (`green` / `yellow` / `red`) y `notes`.
  - `mobility_routines` (`id`, `name`, `category`, `estimated_minutes`, `description`), `mobility_steps` (`order_index`, `title`, `instruction`, `duration_seconds`, `side_aware`) y `mobility_logs` (`routine_id`, `duration_seconds`, `completed_at`).
- **Algoritmo del Semáforo de Readiness (`ReadinessCalculatorService`):**
  - Pondera **horas de sueño** (hasta 35 pts, óptimo en 7.5–9.0 h), **calidad del sueño** (hasta 20 pts), **energía matutina** (hasta 25 pts) y **estrés inverso** (hasta 20 pts), aplicando una penalización de `-3 pts` por zona muscular adolorida (tope `-12 pts`), normalizado a `0–100`:
    - 🟢 **Listo para apretar (`green`, 75–100):** sugiere ir por sobrecarga progresiva en la rutina de hoy.
    - 🟡 **Modo mantenimiento (`yellow`, 50–74):** sugiere mantener cargas o reducir 1 serie si hay fatiga.
    - 🔴 **Descarga / Recuperación (`red`, < 50):** sugiere priorizar cardio suave en caminadora + una micro-rutina postural.
  - La pestaña **Hoy** (`TodayPage`) integra el modal rápido `CheckinModalSheet` (~10s), el semáforo en vivo y accesos directos a la sesión del día (o cardio suave si el readiness es rojo) y a la micro-rutina recomendada según tus molestias.
- **Micro-rutinas posturales incluidas (`mobility_seed.dart`, carga automática offline):**
  1. **Pausa activa: cuello y trapecios** (`cuello_espalda`, 5 min) — ideal frente al PC.
  2. **Descarga de espalda baja y lumbar** (`cuello_espalda`, 7 min) — descompresión lumbar y movilidad torácica.
  3. **Movilidad de cadera y flexores** (`caderas`, 6 min) — contrarresta sedentarismo y mejora sentadilla.
  4. **Salud de muñecas y antebrazos** (`munecas`, 5 min) — descarga teclado/ratón y prepara empujes.
  5. **Calentamiento articular pre-entreno** (`calentamiento`, 8 min) — lubricación articular y activación de core.
- **Reproductor guiado (`MobilityPlayerScreen`) y recordatorio opcional:**
  - Transición automática paso a paso con barra de progreso lineal y circular, aviso de cambio de lado en ejercicios `sideAware`, controles **Anterior**, **Pausa/Reanudar**, **+15s** y **Siguiente**, y guardado automático en `mobility_logs`.
  - Preferencia opcional de recordatorio diario configurable desde la pestaña **Movilidad** y desde **Ajustes** (`user_preferences`).

## Paquetes añadidos
- **`material_ui`**: Componentes de interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*) con esquema v5.
- **`path`**: Construcción segura de rutas para el archivo de base de datos local.
- **`url_launcher`**: Apertura externa bajo demanda de enlaces de video de técnica.
- **`http`**: Cliente HTTP ligero para llamadas REST opcionales a Gemini API.
- **`shared_preferences`**: Almacenamiento local para la API Key personal (BYOK) de Gemini.
- **`sqflite_common_ffi`** *(dev)*: Soporte en memoria para pruebas unitarias de SQLite.
- *(Fase 6 no requirió añadir nuevos paquetes externos).*

## Cómo ejecutar la app
Requisitos: **Flutter SDK** (`>= 3.50`, Dart `^3.14.3`) y **Android SDK** (`minSdk 26`).

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Ejecutar en dispositivo o emulador Android
flutter run

# 3. Análisis estático y pruebas
flutter analyze
flutter test

# 4. Compilar APK de depuración
flutter build apk --debug
```

## Flujo de trabajo Git
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura` … `fase/06-sueno-readiness-movilidad`, ...).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
