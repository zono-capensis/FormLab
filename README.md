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
- [x] **Fase 7:** Progreso, sobrecarga progresiva y analíticas cruzadas.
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
    │   │   └── readiness_calculator_service.dart
    │   ├── data/
    │   │   └── daily_checkin_repository.dart
    │   └── presentation/
    │       ├── today_page.dart
    │       └── widgets/
    │           ├── checkin_modal_sheet.dart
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
    │   │   └── mobility_routine.dart
    │   ├── data/
    │   │   ├── mobility_seed.dart
    │   │   └── mobility_repository.dart
    │   └── presentation/
    │       ├── mobility_page.dart
    │       └── mobility_player_screen.dart
    ├── progress/                            # Pestaña Progreso: Analíticas, volumen, 1RM/PRs y sueño vs. rendimiento
    │   ├── domain/
    │   │   ├── progress_analytics.dart      # Modelos de snapshots, PRs, volumen semanal y correlaciones
    │   │   └── progress_analytics_service.dart # Motor puro Dart (Epley 1RM, PRs, racha, correlaciones)
    │   ├── data/
    │   │   └── progress_repository.dart     # Agregación local sobre SQLite para rangos 7D/30D/90D/Todo
    │   └── presentation/
    │       ├── progress_page.dart           # Filtros de rango, KPIs, consistencia y tarjetas de gráficas
    │       └── widgets/
    │           ├── weekly_volume_chart.dart # Gráfica de barras CustomPaint de volumen semanal
    │           ├── exercise_progression_chart.dart # Curva CustomPaint de 1RM/peso máx + selector + PR
    │           ├── muscle_distribution_card.dart # Distribución de series y volumen por grupo muscular
    │           └── sleep_performance_card.dart # Correlación Readiness / horas de sueño vs. volumen
    └── settings/                            # Ajustes (tema, Gemini API Key BYOK, recordatorio movilidad y SQLite)
        └── presentation/
            └── settings_page.dart
```

## Resumen de módulos implementados
- **Fase 2 (Catálogo y técnica):** Tabla `exercises` (30 ejercicios esenciales), filtros por músculo/equipo y panel visual `ExerciseDetailSheet`.
- **Fase 3 (Motor de rutinas):** Tablas `routines` y `routine_exercises`, generador offline (`RoutineGeneratorService`) y constructor manual con reordenamiento.
- **Fase 4 (Sesión activa y cardio):** Tablas `workout_sessions`, `workout_sets` y `cardio_sessions`, historial fantasma, temporizador resiliente por timestamp (`RestTimerController`) y módulo de cardio MET/ACSM.
- **Fase 5 (Adaptación e IA opcional):** Reemplazo en vivo 100% offline (`ExerciseAdaptationService`), sugerencias de complementarios y Coach IA opcional con Gemini REST API BYOK configurable desde **Ajustes**.
- **Fase 6 (Sueño, readiness y movilidad):** Esquema v5 (`daily_checkins` extendido + `mobility_routines`, `mobility_steps`, `mobility_logs`), semáforo 0–100 (`ReadinessCalculatorService`), 5 micro-rutinas guiadas y reproductor `MobilityPlayerScreen`.

## Progreso, Sobrecarga Progresiva y Analíticas Cruzadas (Fase 7)
- **Motor de analíticas (`ProgressAnalyticsService` + `ProgressRepository`):**
  - **Volumen semanal y por grupo muscular:** Suma `weightKg × reps` agrupado por semana ISO (lunes) y por `primaryMuscle`, junto al conteo de series efectivas.
  - **Cálculo de 1RM estimado (fórmula de Epley):** `1RM = peso × (1 + reps / 30)` (con `1RM = peso` para `reps == 1` y resguardo seguro ante valores `<= 0`).
  - **Detección automática de PRs:** Calcula el mayor peso levantado y el mayor 1RM estimado histórico por ejercicio.
  - **Resumen de consistencia y racha:** Contabiliza sesiones de fuerza, minutos de cardio, minutos de movilidad, días con check-in en ventanas de **7D / 30D** y racha actual de días consecutivos con actividad.
  - **Correlación Sueño / Readiness vs. Rendimiento:** Cruza `workout_sessions` con `daily_checkins` por fecha (`YYYY-MM-DD`) para comparar el volumen promedio levantado según semáforo (`green` / `yellow` / `red`) o rango de sueño (`< 6 h`, `6–7.5 h`, `> 7.5 h`), protegiendo siempre contra divisiones por cero.
- **Gráficas y visualizaciones (`CustomPaint` nativo sin dependencias pesadas):**
  - Filtros de rango **7D**, **30D**, **90D** y **Todo** con tarjetas KPI superiores y banda de consistencia `7D / 30D`.
  - `WeeklyVolumeChartCard`: gráfica de barras redondeadas en `CustomPaint` destacando la semana pico.
  - `MuscleDistributionCard`: barras horizontales comparando series efectivas y volumen por músculo principal.
  - `ExerciseProgressionCard`: selector de ejercicio (priorizando los que tienen historial), insignia de **PR actual**, conmutador **1RM est. (Epley) / Peso máximo** y curva suave en `CustomPaint` con área degradada y estados vacíos claros (*"Registra 2 sesiones de este ejercicio para ver tu curva de progreso"*).
  - `SleepPerformanceCard`: comparativa alternable entre **Por Readiness** y **Por horas de sueño**.

## Paquetes añadidos
- **`material_ui`**: Componentes de interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*) con esquema v5.
- **`path`**: Construcción segura de rutas para el archivo de base de datos local.
- **`url_launcher`**: Apertura externa bajo demanda de enlaces de video de técnica.
- **`http`**: Cliente HTTP ligero para llamadas REST opcionales a Gemini API.
- **`shared_preferences`**: Almacenamiento local para la API Key personal (BYOK) de Gemini.
- **`sqflite_common_ffi`** *(dev)*: Soporte en memoria para pruebas unitarias de SQLite.
- *(Fase 7 implementó todas las gráficas con `CustomPaint` nativo sin añadir dependencias externas).*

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
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura` … `fase/07-progreso-analiticas`, ...).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
