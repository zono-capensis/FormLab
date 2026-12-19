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
- [ ] **Fase 5:** Adaptación inteligente, reemplazo en vivo e integración IA (Gemini).
- [ ] **Fase 6:** Sueño, *readiness* diario y micro-rutinas de movilidad.
- [ ] **Fase 7:** Progreso, sobrecarga progresiva y analíticas cruzadas.
- [ ] **Fase 8:** Integración con Macrolab/ChefIA y build de release APK.

## Arquitectura y estructura de carpetas (Feature-First)
Proyecto Flutter configurado con paquete `com.zonocapensis.formlab` y Android `minSdk 26` (preparado para futura integración con Health Connect).

```text
lib/
├── main.dart                                # Punto de entrada e inicialización de tema y BD local
├── app.dart                                 # Widget raíz MaterialApp (Material 3 oscuro/claro)
├── core/
│   ├── database/
│   │   ├── app_database.dart                # Capa SQLite offline-first (v4, migraciones y seed automático)
│   │   ├── database_tables.dart             # Esquema v4: preferencias, check-ins, ejercicios, rutinas, sesiones y cardio
│   │   └── models/
│   │       └── daily_checkin.dart           # Modelo DailyCheckin y enum ReadinessLevel
│   ├── router/
│   │   ├── app_routes.dart                  # Rutas principales (/, /settings, /workout/catalog, /generator, /builder, /detail, /active, /cardio)
│   │   └── main_shell.dart                  # Scaffold principal con AppBar, IndexedStack y NavigationBar
│   ├── theme/
│   │   ├── app_colors.dart                  # Paleta técnica/deportiva y colores semánticos de readiness
│   │   ├── app_theme.dart                   # Temas Material 3 claro y oscuro
│   │   └── theme_controller.dart            # Persistencia del tema en user_preferences
│   └── widgets/
│       └── section_card.dart                # Componentes base reutilizables (SectionCard, StatusPill, etc.)
└── features/
    ├── today/                               # Pestaña Hoy (semáforo de readiness y check-in matutino)
    │   └── presentation/
    │       ├── today_page.dart
    │       └── widgets/
    │           ├── morning_checkin_card.dart
    │           └── readiness_card.dart
    ├── workout/                             # Pestaña Entreno: Sesiones activas, Cardio, Rutinas y Catálogo
    │   ├── domain/
    │   │   ├── exercise.dart                # Modelo Exercise + enums de músculo, patrón, equipo y fatiga
    │   │   ├── routine.dart                 # Modelos Routine, RoutineDay, RoutineExercise y RoutineGoal
    │   │   ├── routine_generator_service.dart # Motor puro Dart de generación offline de rutinas
    │   │   ├── workout_session.dart         # Modelos WorkoutSession y WorkoutSet + estimación de calorías
    │   │   ├── cardio_session.dart          # Modelo CardioSession, CardioType y estimador MET/ACSM
    │   │   └── rest_timer_controller.dart   # Temporizador de descanso resiliente por timestamp exacto
    │   ├── data/
    │   │   ├── exercise_seed.dart           # Seed inicial con 30 ejercicios esenciales en español
    │   │   ├── exercise_repository.dart     # Búsqueda sin tildes y filtros offline-first
    │   │   ├── routine_repository.dart      # CRUD transaccional de rutinas en SQLite
    │   │   ├── workout_session_repository.dart # Persistencia de sesiones y consulta de historial fantasma
    │   │   └── cardio_repository.dart       # Persistencia y listado reciente de sesiones de cardio
    │   └── presentation/
    │       ├── workout_page.dart            # Entreno libre, Cardio, Mis Rutinas, Generador y Catálogo
    │       ├── active_workout_screen.dart   # Sesión activa con cronómetro, historial fantasma y resumen final
    │       ├── cardio_page.dart             # Módulo de cardio/caminadora con cálculo MET e historial reciente
    │       ├── routine_generator_page.dart  # Asistente paso a paso (Configuración → Vista previa → Guardar)
    │       ├── routine_builder_page.dart    # Constructor manual (días, selector catálogo, series/reps y reorden)
    │       ├── routine_detail_page.dart     # Detalle por días + botón "Iniciar entrenamiento"
    │       ├── exercise_catalog_page.dart   # Explorador con búsqueda y FilterChip de músculo y equipo
    │       └── widgets/
    │           ├── exercise_card.dart       # Tarjeta limpia con músculo, equipo y nivel de fatiga
    │           ├── exercise_detail_sheet.dart # ModalBottomSheet visual de postura, error común y video
    │           ├── exercise_picker_sheet.dart # Selector modal del catálogo para constructor y sesión libre
    │           ├── routine_exercise_tile.dart # Fila de ejercicio en rutina con acceso directo a técnica
    │           └── rest_timer_banner.dart   # Banner inferior persistente (-15s, +15s, Omitir)
    ├── mobility/                            # Pestaña Movilidad (micro-rutinas posturales para PC)
    │   └── presentation/
    │       └── mobility_page.dart
    ├── progress/                            # Pestaña Progreso (gráficas de volumen y sueño)
    │   └── presentation/
    │       └── progress_page.dart
    └── settings/                            # Ajustes (tema, Gemini API Key, Macrolab/ChefIA y SQLite)
        └── presentation/
            └── settings_page.dart
```

## Catálogo de ejercicios y técnica visual (Fase 2)
- **Esquema SQLite v2 (`exercises`):** Almacena `id`, `name`, `description`, `primary_muscle`, `secondary_muscles` (JSON), `movement_pattern`, `equipment`, `fatigue_level`, `joint_friendly_tags` (JSON), `posture_cues` (JSON), `common_mistake`, `media_asset` y `video_url`, con índices por músculo principal, equipamiento y patrón de movimiento.
- **Seed automático offline:** Al abrir la base de datos por primera vez, `AppDatabase` carga automáticamente los **30 ejercicios esenciales** definidos en `exercise_seed.dart`.
- **Panel visual de técnica:** `ExerciseDetailSheet` accesible desde el Catálogo, desde el detalle de rutinas y durante una sesión activa sin perder progreso.

## Motor de rutinas y generador offline (Fase 3)
- **Esquema SQLite v3 (`routines` y `routine_exercises`):** Tablas relacionales con borrado en cascada (`ON DELETE CASCADE`) para días y ejercicios ordenados.
- **Generador offline (`RoutineGeneratorService`):** Splits automáticos (`2–3` días Full Body, `4` días Torso/Pierna, `5` días PPL + Torso/Pierna), ajuste de volumen por tiempo (`30`/`45`/`60`/`75` min), prescripción por objetivo (`recomposición`, `fuerza`, `hipertrofia`, `resistencia`), filtrado por equipamiento y cobertura biomecánica sin duplicados en el mismo día.
- **Vistas:** `RoutineGeneratorPage`, `RoutineBuilderPage` (con `ExercisePickerSheet` y `ReorderableListView`) y `RoutineDetailPage`.

## Sesión activa, historial fantasma, temporizador y cardio (Fase 4)
- **Esquema SQLite v4 (`workout_sessions`, `workout_sets` y `cardio_sessions`):**
  - `workout_sessions`: `id`, `routine_id` (nullable para entreno libre, `ON DELETE SET NULL`), `routine_day_name`, `started_at`, `ended_at`, `duration_seconds`, `total_volume`, `estimated_calories`, `notes`.
  - `workout_sets`: `id`, `session_id` (`FK → workout_sessions` con `ON DELETE CASCADE`), `exercise_id` (`FK → exercises`), `set_number`, `weight_kg`, `reps`, `is_completed`, `completed_at`.
  - `cardio_sessions`: `id`, `type` (`caminadora`, `caminata`, `bicicleta`, `eliptica`, `otro`), `duration_minutes`, `incline_percent`, `speed_kmh`, `distance_km`, `steps`, `estimated_calories`, `notes`, `created_at`.
  - **Consulta de historial fantasma:** `AppDatabase.getLastCompletedSetsForExercise` consulta la última sesión completada del ejercicio (ordenada por `ended_at DESC`) y devuelve sus series completadas para mostrar `Últ: X kg × Y` como referencia sutil y autocompletado en un toque.
- **Sesión activa (`ActiveWorkoutScreen`):**
  - Accesible desde cualquier día de una rutina (**Iniciar entrenamiento**) o desde **Entreno libre** en `WorkoutPage`.
  - Cronómetro de duración total basado en timestamp (`_startedAt`), edición rápida de kg/reps, añadir/quitar series o ejercicios al vuelo, acceso a `ExerciseDetailSheet` sin perder estado y diálogo de resumen final (duración, volumen, series y calorías estimadas).
- **Temporizador de descanso resiliente (`RestTimerController` + `RestTimerBanner`):**
  - Arranca automáticamente con el `restSeconds` del ejercicio al completar una serie y muestra un banner persistente inferior con `-15s`, `+15s` y `Omitir`.
  - Calcula el tiempo restante comparando un `DateTime` exacto de finalización (`_endAt`) contra el reloj del sistema, sincronizando al volver del segundo plano (`WidgetsBindingObserver` en `AppLifecycleState.resumed`), con aviso háptico (`HapticFeedback.heavyImpact`) y sonido ligero del sistema (`SystemSound.play`) sin requerir plugins nativos adicionales.
- **Módulo de Cardio y Caminadora (`CardioPage` + `CardioCalorieEstimator`):**
  - Registro por modalidad (Caminadora, Caminata, Bicicleta, Elíptica, Otro) con duración, velocidad, inclinación, distancia y pasos.
  - Estimación automática de calorías mediante ecuaciones MET / ACSM editable manualmente (con opción **Recalcular**) e historial reciente con borrado.

## Paquetes añadidos
- **`material_ui`**: Componentes de interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*) con esquema v4.
- **`path`**: Construcción segura de rutas para el archivo de base de datos local.
- **`url_launcher`**: Apertura externa bajo demanda de enlaces de video de técnica.
- **`sqflite_common_ffi`** *(dev)*: Soporte en memoria para pruebas unitarias de SQLite.
- *(Fase 4 no requirió añadir nuevos paquetes externos).*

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
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura`, `fase/02-catalogo-tecnica`, `fase/03-motor-rutinas`, `fase/04-sesion-activa-cardio`, ...).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
