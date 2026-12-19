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
│   ├── ai/
│   │   ├── ai_settings_repository.dart      # Persistencia local segura de Gemini API Key (BYOK)
│   │   └── gemini_coach_service.dart        # Cliente REST HTTP ligero de Gemini con fallback offline total
│   ├── database/
│   │   ├── app_database.dart                # Capa SQLite offline-first (v4, migraciones y seed automático)
│   │   ├── database_tables.dart             # Esquema v4: preferencias, check-ins, ejercicios, rutinas, sesiones y cardio
│   │   └── models/
│   │       └── daily_checkin.dart           # Modelo DailyCheckin y enum ReadinessLevel
│   ├── router/
│   │   ├── app_routes.dart                  # Rutas principales (/, /settings, /workout/*)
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
    ├── workout/                             # Pestaña Entreno: Sesiones activas, Cardio, Rutinas, Adaptación y Catálogo
    │   ├── domain/
    │   │   ├── exercise.dart                # Modelo Exercise + enums de músculo, patrón, equipo y fatiga
    │   │   ├── exercise_adaptation_service.dart # Motor offline de reemplazos dinámicos y complementarios
    │   │   ├── routine.dart                 # Modelos Routine, RoutineDay, RoutineExercise y RoutineGoal
    │   │   ├── routine_generator_service.dart # Motor puro Dart de generación offline de rutinas
    │   │   ├── workout_session.dart         # Modelos WorkoutSession y WorkoutSet + estimación de calorías
    │   │   ├── cardio_session.dart          # Modelo CardioSession, CardioType y estimador MET/ACSM
    │   │   └── rest_timer_controller.dart   # Temporizador de descanso resiliente por timestamp exacto
    │   ├── data/
    │   │   ├── exercise_seed.dart           # Seed inicial con 30 ejercicios esenciales en español
    │   │   ├── exercise_repository.dart     # Búsqueda sin tildes y filtros offline-first
    │   │   ├── routine_repository.dart      # CRUD transaccional, reemplazo y adición de ejercicios en rutinas
    │   │   ├── workout_session_repository.dart # Persistencia de sesiones y consulta de historial fantasma
    │   │   └── cardio_repository.dart       # Persistencia y listado reciente de sesiones de cardio
    │   └── presentation/
    │       ├── workout_page.dart            # Entreno libre, Cardio, Mis Rutinas, Generador y Catálogo
    │       ├── active_workout_screen.dart   # Sesión activa con reemplazo en vivo, complementarios, Coach IA y timer
    │       ├── cardio_page.dart             # Módulo de cardio/caminadora con cálculo MET e historial reciente
    │       ├── routine_generator_page.dart  # Asistente paso a paso (Configuración → Vista previa → Guardar)
    │       ├── routine_builder_page.dart    # Constructor manual (días, selector catálogo, series/reps y reorden)
    │       ├── routine_detail_page.dart     # Detalle por días, complementarios, Coach IA e "Iniciar entrenamiento"
    │       ├── exercise_catalog_page.dart   # Explorador con búsqueda y FilterChip de músculo y equipo
    │       └── widgets/
    │           ├── exercise_card.dart       # Tarjeta limpia con músculo, equipo y nivel de fatiga
    │           ├── exercise_detail_sheet.dart # ModalBottomSheet visual de postura, error común y video
    │           ├── exercise_picker_sheet.dart # Selector modal del catálogo para constructor y sesión libre
    │           ├── exercise_swap_sheet.dart # ModalBottomSheet de reemplazo en vivo (hoy o actualizar rutina)
    │           ├── complementary_suggestions_card.dart # Tarjeta de 1-2 complementarios con botón "Agregar"
    │           ├── ai_coach_sheet.dart      # Modal "Preguntar al Coach IA" con prompts rápidos y fallback offline
    │           ├── routine_exercise_tile.dart # Fila de ejercicio en rutina con acceso directo a técnica
    │           └── rest_timer_banner.dart   # Banner inferior persistente (-15s, +15s, Omitir)
    ├── mobility/                            # Pestaña Movilidad (micro-rutinas posturales para PC)
    │   └── presentation/
    │       └── mobility_page.dart
    ├── progress/                            # Pestaña Progreso (gráficas de volumen y sueño)
    │   └── presentation/
    │       └── progress_page.dart
    └── settings/                            # Ajustes (tema, Gemini API Key BYOK, Macrolab/ChefIA y SQLite)
        └── presentation/
            └── settings_page.dart
```

## Catálogo de ejercicios y técnica visual (Fase 2)
- **Esquema SQLite v2 (`exercises`):** Almacena metadatos técnicos, patrones biomecánicos, fatiga, etiquetas articulares (`joint_friendly_tags`), claves posturales y error común, con carga semilla automática de **30 ejercicios esenciales**.
- **Panel visual de técnica:** `ExerciseDetailSheet` accesible desde el Catálogo, el detalle de rutinas, el selector de reemplazo y durante una sesión activa sin perder progreso.

## Motor de rutinas y generador offline (Fase 3)
- **Esquema SQLite v3 (`routines` y `routine_exercises`):** Tablas relacionales con borrado en cascada (`ON DELETE CASCADE`) para días y ejercicios ordenados.
- **Generador offline (`RoutineGeneratorService`):** Splits automáticos (`2–3` días Full Body, `4` días Torso/Pierna, `5` días PPL + Torso/Pierna), ajuste por tiempo (`30`/`45`/`60`/`75` min), prescripción por objetivo y filtrado multi-equipo.

## Sesión activa, historial fantasma, temporizador y cardio (Fase 4)
- **Esquema SQLite v4 (`workout_sessions`, `workout_sets` y `cardio_sessions`):** Registro transaccional de sesiones de fuerza/cardio y consulta `getLastCompletedSetsForExercise` para el historial fantasma (`Últ: X kg × Y`).
- **Temporizador de descanso resiliente (`RestTimerController` + `RestTimerBanner`):** Calculado por timestamp exacto (`_endAt`) con sincronización al volver del segundo plano (`WidgetsBindingObserver`), controles `-15s`, `+15s` y `Omitir`, y aviso háptico/sonoro ligero.
- **Módulo de Cardio y Caminadora (`CardioPage` + `CardioCalorieEstimator`):** Estimación MET/ACSM editable e historial reciente.

## Adaptación inteligente, reemplazo en vivo e IA opcional (Fase 5)
- **Motor de reemplazo dinámico 100% offline (`ExerciseAdaptationService`):**
  - Filtra alternativas compatibles del catálogo local según 3 ejes:
    - **Sin equipo / ocupado:** mismo `primaryMuscle` y prioridad al mismo `movementPattern` con distinto `equipment`.
    - **Menor fatiga / baja energía:** mismo grupo muscular con menor `fatigueLevel`.
    - **Molestia articular:** filtra por `jointFriendlyTags` (`low_back_safe`, `wrist_friendly`, `knee_friendly`).
  - Ordena las sugerencias priorizando la coincidencia de patrón de movimiento + músculo principal.
- **Reemplazo en vivo (`ExerciseSwapSheet`):**
  - Accesible desde el botón **Cambiar** de cada ejercicio dentro de `ActiveWorkoutScreen`.
  - Permite aplicar el reemplazo **Solo para hoy** (por defecto, conservando el progreso y cargando el historial fantasma del nuevo ejercicio) o **Actualizar en la rutina** (`routine_exercises` en SQLite).
- **Sugerencias de ejercicios complementarios (`ComplementarySuggestionsCard`):**
  - Analiza los músculos y patrones trabajados tanto en `RoutineDetailPage` como al final de `ActiveWorkoutScreen` y sugiere 1–2 complementarios ausentes (deltoide posterior, estabilidad de core, cadena posterior) agregables con un toque.
- **Coach IA opcional con Gemini REST API (BYOK — `GeminiCoachService`):**
  - Implementado mediante peticiones HTTP directas (`package:http`) al endpoint REST de Gemini (`gemini-2.5-flash`) enviando la clave en el header `x-goog-api-key`, con timeout de 12s y **fallback automático 100% offline** si no hay clave o conexión.
  - Disponible mediante el botón **Preguntar al Coach IA** (`AiCoachSheet`) en `RoutineDetailPage` y `ActiveWorkoutScreen`, así como en el botón **¿Por qué?** de `ExerciseSwapSheet`.
- **Cómo configurar tu API Key de Gemini desde Ajustes:**
  1. Abre el icono de **Ajustes** (⚙️) en la barra superior de FormLab.
  2. En la sección **Inteligencia Artificial (BYOK)**, pega tu API Key personal de Google AI Studio.
  3. Pulsa **Guardar clave**. La clave se almacena únicamente en local en tu dispositivo (`SharedPreferences`) y nunca se incluye en el código fuente. Puedes eliminarla en cualquier momento para volver al modo offline puro.

## Paquetes añadidos
- **`material_ui`**: Componentes de interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*) con esquema v4.
- **`path`**: Construcción segura de rutas para el archivo de base de datos local.
- **`url_launcher`**: Apertura externa bajo demanda de enlaces de video de técnica.
- **`http`**: Cliente HTTP ligero para llamadas REST opcionales a Gemini API.
- **`shared_preferences`**: Almacenamiento local para la API Key personal (BYOK) de Gemini.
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
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura`, `fase/02-catalogo-tecnica`, `fase/03-motor-rutinas`, `fase/04-sesion-activa-cardio`, `fase/05-adaptacion-ia`, ...).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
