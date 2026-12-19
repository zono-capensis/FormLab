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
- [ ] **Fase 4:** Sesión activa, temporizador en segundo plano y cardio.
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
│   │   ├── app_database.dart                # Capa SQLite offline-first (v3, migraciones y seed automático)
│   │   ├── database_tables.dart             # Esquema v3: user_preferences, daily_checkins, exercises, routines, routine_exercises
│   │   └── models/
│   │       └── daily_checkin.dart           # Modelo DailyCheckin y enum ReadinessLevel
│   ├── router/
│   │   ├── app_routes.dart                  # Rutas principales (/, /settings, /workout/catalog, /workout/generator, /workout/builder, /workout/detail)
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
    ├── workout/                             # Pestaña Entreno: Motor de rutinas y Catálogo técnico
    │   ├── domain/
    │   │   ├── exercise.dart                # Modelo Exercise + enums de músculo, patrón, equipo y fatiga
    │   │   ├── routine.dart                 # Modelos Routine, RoutineDay, RoutineExercise y RoutineGoal
    │   │   └── routine_generator_service.dart # Motor puro Dart de generación offline de rutinas
    │   ├── data/
    │   │   ├── exercise_seed.dart           # Seed inicial con 30 ejercicios esenciales en español
    │   │   ├── exercise_repository.dart     # Búsqueda sin tildes y filtros offline-first
    │   │   └── routine_repository.dart      # CRUD transaccional de rutinas en SQLite
    │   └── presentation/
    │       ├── workout_page.dart            # Mis Rutinas + accesos a Generador, Constructor Manual y Catálogo
    │       ├── routine_generator_page.dart  # Asistente paso a paso (Configuración → Vista previa → Guardar)
    │       ├── routine_builder_page.dart    # Constructor manual (días, selector catálogo, series/reps y reorden)
    │       ├── routine_detail_page.dart     # Detalle por días, renombrar, editar y eliminar rutina
    │       ├── exercise_catalog_page.dart   # Explorador con búsqueda y FilterChip de músculo y equipo
    │       └── widgets/
    │           ├── exercise_card.dart       # Tarjeta limpia con músculo, equipo y nivel de fatiga
    │           ├── exercise_detail_sheet.dart # ModalBottomSheet visual de postura, error común y video
    │           ├── exercise_picker_sheet.dart # Selector modal del catálogo para el constructor manual
    │           └── routine_exercise_tile.dart # Fila de ejercicio en rutina con acceso directo a técnica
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
- **Esquema SQLite v2 (`exercises`):** Almacena `id`, `name`, `description`, `primary_muscle`, `secondary_muscles` (JSON), `movement_pattern`, `equipment`, `fatigue_level`, `joint_friendly_tags` (JSON: `low_back_safe`, `wrist_friendly`, `knee_friendly`, `shoulder_friendly`, `elbow_friendly`), `posture_cues` (JSON), `common_mistake`, `media_asset` y `video_url`, con índices por músculo principal, equipamiento y patrón de movimiento.
- **Seed automático offline:** Al abrir la base de datos por primera vez, `AppDatabase` carga automáticamente los **30 ejercicios esenciales** definidos en `exercise_seed.dart` distribuidos entre pecho, espalda, hombro, cuádriceps, femoral/glúteo, bíceps, tríceps y core.
- **Panel visual de técnica:** `ExerciseDetailSheet` (`ModalBottomSheet` deslizable) accesible tanto desde el Catálogo (`/workout/catalog`) como al tocar cualquier ejercicio dentro de una rutina.

## Motor de rutinas y generador offline (Fase 3)
- **Esquema SQLite v3 (`routines` y `routine_exercises`):**
  - `routines`: `id`, `name`, `description`, `goal` (`recomposicion`, `fuerza`, `hipertrofia`, `resistencia`), `days_per_week`, `estimated_minutes`, `is_generated`, `created_at`.
  - `routine_exercises`: `id`, `routine_id` (`FK → routines` con `ON DELETE CASCADE`), `day_index` (`1..N`), `day_name`, `exercise_id` (`FK → exercises`), `order_index`, `target_sets`, `target_reps`, `rest_seconds`.
- **Algoritmo del generador offline (`RoutineGeneratorService`):**
  - **Selección de split por días:** `2` o `3` días → *Full Body (A/B/C)*; `4` días → *Torso / Pierna (A/B)*; `5` días → *Push / Pull / Legs + Torso / Pierna*.
  - **Ajuste por tiempo de sesión:** `30 min` (4 ejercicios, 2-3 series), `45 min` (5 ejercicios, 3 series), `60 min` (6 ejercicios, 3-4 series), `75 min` (7 ejercicios, 3-4 series).
  - **Prescripción por objetivo:** *Fuerza* (`4-6` reps, `150s` descanso en compuestos), *Hipertrofia* (`8-10` / `10-15` reps, `75-105s`), *Recomposición* (`8-12` / `12-15` reps, `60-90s`), *Resistencia* (`15-20` reps, `45s`).
  - **Cobertura biomecánica y variedad:** Asigna ejercicios por ranuras de patrón de movimiento (empuje, jalón, rodilla, bisagra de cadera, core y aislamiento) respetando el equipamiento seleccionado, evitando duplicados el mismo día y priorizando ejercicios aún no usados en días previos.
- **Organización de vistas nuevas en Entreno:**
  - `WorkoutPage`: Accesos rápidos (**Generar rutina**, **Crear manual**), listado en vivo **Mis Rutinas** (ver detalle, renombrar, editar o eliminar) y acceso directo al **Catálogo de ejercicios**.
  - `RoutineGeneratorPage`: Asistente en 2 pasos (configuración de días, tiempo, objetivo y equipo → vista previa editable por días con variantes y botón **Guardar rutina**).
  - `RoutineBuilderPage`: Constructor manual completo para nombrar la rutina, gestionar días, agregar ejercicios desde `ExercisePickerSheet`, ajustar series/reps/descanso y reordenar arrastrando (`ReorderableListView`).
  - `RoutineDetailPage`: Detalle por días con consulta inmediata de postura y técnica (`ExerciseDetailSheet`) al tocar cualquier ejercicio.

## Paquetes añadidos
- **`material_ui`**: Componentes de interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*) con esquema v3 (`user_preferences`, `daily_checkins`, `exercises`, `routines`, `routine_exercises`).
- **`path`**: Construcción segura de rutas para el archivo de base de datos local.
- **`url_launcher`**: Apertura externa bajo demanda de enlaces de video de técnica (con diálogo de respaldo para copiar enlace).
- **`sqflite_common_ffi`** *(dev)*: Soporte en memoria para pruebas unitarias de SQLite.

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
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura`, `fase/02-catalogo-tecnica`, `fase/03-motor-rutinas`, ...).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
