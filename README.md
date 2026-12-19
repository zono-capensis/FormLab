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
- [ ] **Fase 3:** Motor de rutinas (constructor manual y generador offline).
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
│   │   ├── app_database.dart                # Capa SQLite offline-first (v2, migraciones y seed automático)
│   │   ├── database_tables.dart             # Esquema v2: user_preferences, daily_checkins y exercises
│   │   └── models/
│   │       └── daily_checkin.dart           # Modelo DailyCheckin y enum ReadinessLevel
│   ├── router/
│   │   ├── app_routes.dart                  # Rutas principales (/, /settings, /workout/catalog)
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
    ├── workout/                             # Pestaña Entreno + Catálogo técnico de ejercicios
    │   ├── domain/
    │   │   └── exercise.dart                # Modelo Exercise + enums de músculo, patrón, equipo y fatiga
    │   ├── data/
    │   │   ├── exercise_seed.dart           # Seed inicial con 30 ejercicios esenciales en español
    │   │   └── exercise_repository.dart     # Búsqueda sin tildes y filtros offline-first
    │   └── presentation/
    │       ├── workout_page.dart            # Acceso rápido al catálogo + módulos de rutinas/sesión/cardio
    │       ├── exercise_catalog_page.dart   # Explorador con búsqueda y FilterChip de músculo y equipo
    │       └── widgets/
    │           ├── exercise_card.dart       # Tarjeta limpia con músculo, equipo y nivel de fatiga
    │           └── exercise_detail_sheet.dart # ModalBottomSheet visual de postura, error común y video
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
- **Seed automático offline:** Al abrir la base de datos por primera vez (o tras migrar desde v1), `AppDatabase` carga automáticamente los **30 ejercicios esenciales** definidos en `exercise_seed.dart` distribuidos entre pecho, espalda, hombro, cuádriceps, femoral/glúteo, bíceps, tríceps y core.
- **Rutas y componentes de técnica:**
  - Ruta `/workout/catalog` (`AppRoutes.exerciseCatalog`) → `ExerciseCatalogPage` con barra de búsqueda y `FilterChip` por grupo muscular y equipamiento.
  - `ExerciseDetailSheet` (`ModalBottomSheet` deslizable) → zona visual preparada para animación GIF/WebP con indicador de músculo principal y secundarios, claves posturales numeradas, recuadro de error común a evitar, etiquetas técnicas/articulares y botón **Ver video de técnica** bajo demanda.

## Paquetes añadidos
- **`material_ui`**: Componentes de interfaz Material 3 (Flutter 3.50+).
- **`sqflite`**: Base de datos SQLite local (*offline-first*) con esquema v2 (`user_preferences`, `daily_checkins`, `exercises`).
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
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura`, `fase/02-catalogo-tecnica`, ...).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
