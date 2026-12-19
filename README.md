# FormLab 🏋️‍♂️🧠

Entrenador personal adaptativo con IA en **Flutter**. Diseñado para cerrar el ecosistema de salud junto a **Macrolab** (nutrición y macros) y **ChefIA** (recetas altas en proteína).

## Características planeadas
- **Motor de rutinas adaptativas:** Generación desde cero, sugerencias de complementarios y reemplazo dinámico en vivo por equipo disponible o fatiga.
- **Guías visuales de técnica:** Animaciones ligeras (GIF/WebP), *cues* posturales y video bajo demanda.
- **Sesión activa y cardio:** Historial fantasma, temporizador de descanso en segundo plano y módulo de caminadora.
- **Readiness y movilidad:** Check-in diario de sueño/energía y micro-rutinas posturales para sesiones largas frente al PC.
- **Ecosistema conectado:** Integración de gasto calórico con **Macrolab** y sugerencias post-entreno vía Deep Link a **ChefIA**.

## Hoja de ruta (8 Fases)
- [ ] **Fase 1:** Base, arquitectura Flutter (4 pestañas) y almacenamiento local.
- [ ] **Fase 2:** Catálogo de ejercicios, etiquetas y panel visual de postura.
- [ ] **Fase 3:** Motor de rutinas (constructor manual y generador offline).
- [ ] **Fase 4:** Sesión activa, temporizador en segundo plano y cardio.
- [ ] **Fase 5:** Adaptación inteligente, reemplazo en vivo e integración IA (Gemini).
- [ ] **Fase 6:** Sueño, *readiness* diario y micro-rutinas de movilidad.
- [ ] **Fase 7:** Progreso, sobrecarga progresiva y analíticas cruzadas.
- [ ] **Fase 8:** Integración con Macrolab/ChefIA y build de release APK.

## Flujo de trabajo Git
- Cada fase se desarrolla en una rama propia (`fase/01-base-arquitectura`, `fase/02-...`).
- Cada commit incluye actualización del `README.md`.
- Al finalizar y probar la fase, se hace merge a `main`.
