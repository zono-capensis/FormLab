// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'FormLab';

  @override
  String get navToday => 'Hoy';

  @override
  String get navWorkout => 'Entreno';

  @override
  String get navMobility => 'Movilidad';

  @override
  String get navProgress => 'Progreso';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonRename => 'Renombrar';

  @override
  String get commonContinue => 'Continuar';

  @override
  String get commonAdd => 'Agregar';

  @override
  String get commonAll => 'Todos';

  @override
  String get commonAllFem => 'Todas';

  @override
  String get commonView => 'Ver';

  @override
  String get commonOffline => 'Offline';

  @override
  String get commonCopyLink => 'Copiar enlace';

  @override
  String get commonLinkCopied => 'Enlace copiado al portapapeles';

  @override
  String commonDaysCount(int count) {
    return '$count días';
  }

  @override
  String commonMinCount(int count) {
    return '$count min';
  }

  @override
  String commonApproxMin(int count) {
    return '~$count min';
  }

  @override
  String commonSetsCount(int count) {
    return '$count series';
  }

  @override
  String commonExercisesCount(int count) {
    return '$count ejercicios';
  }

  @override
  String commonStepsCount(int count) {
    return '$count pasos';
  }

  @override
  String get settingsAppearanceSection => 'Apariencia';

  @override
  String get settingsThemeTitle => 'Tema de la aplicación';

  @override
  String get settingsThemeSubtitle =>
      'Por defecto en Sistema; se guarda localmente en este dispositivo.';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsLanguageSection => 'Idioma';

  @override
  String get settingsLanguageTitle => 'Idioma de la aplicación';

  @override
  String get settingsLanguageSubtitle =>
      'Se aplica al instante y se guarda localmente en este dispositivo.';

  @override
  String get settingsLanguageSystem => 'Sistema';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsAiSection => 'Inteligencia Artificial (BYOK)';

  @override
  String get settingsGeminiKeyTitle => 'Gemini API Key';

  @override
  String get settingsGeminiKeyConfigured => 'Configurada';

  @override
  String get settingsGeminiKeyOfflineMode => 'Modo offline';

  @override
  String get settingsGeminiKeyDesc =>
      'Opcional (Bring Your Own Key). Se guarda únicamente en tu dispositivo para el botón \"Preguntar al Coach IA\". Sin clave, FormLab usa su motor de adaptación 100% offline.';

  @override
  String get settingsGeminiKeyLabel => 'Tu API Key de Google AI Studio';

  @override
  String get settingsGeminiShowKey => 'Mostrar clave';

  @override
  String get settingsGeminiHideKey => 'Ocultar clave';

  @override
  String get settingsGeminiSaveKey => 'Guardar clave';

  @override
  String get settingsGeminiKeySavedMsg =>
      'API Key de Gemini guardada localmente en este dispositivo.';

  @override
  String get settingsGeminiKeyClearedMsg =>
      'API Key eliminada. Coach IA funcionará en modo offline.';

  @override
  String get settingsMobilityReminderSection => 'Recordatorio de movilidad';

  @override
  String get settingsMobilityReminderTitle => 'Pausa postural diaria';

  @override
  String settingsMobilityReminderActive(String time) {
    return 'Preferencia activa: $time';
  }

  @override
  String settingsMobilityReminderInactive(String time) {
    return 'Desactivado · hora sugerida $time';
  }

  @override
  String get settingsEcosystemSection => 'Ecosistema (Macrolab & ChefLab)';

  @override
  String get settingsHealthConnectTitle => 'Preparación Health Connect';

  @override
  String get settingsHealthConnectOn =>
      'Activo · lee Sueño, RHR y HRV (con permiso explícito)';

  @override
  String get settingsHealthConnectOff =>
      'Actívalo para leer Sueño, RHR y HRV desde Android Health Connect';

  @override
  String get settingsMacrolabDesc =>
      'Exporta fecha, duración, volumen, calorías y readiness en JSON.';

  @override
  String get settingsMacrolabExportBtn => 'Exportar resumen de hoy (JSON)';

  @override
  String get settingsMacrolabDialogTitle => 'Resumen de hoy (Macrolab)';

  @override
  String get settingsMacrolabDialogDesc =>
      'JSON estructurado listo para importar o compartir con Macrolab:';

  @override
  String get settingsMacrolabCopyJson => 'Copiar JSON';

  @override
  String get settingsMacrolabCopiedMsg =>
      'Resumen JSON de hoy copiado al portapapeles.';

  @override
  String get settingsChefLabDesc =>
      'Deep Link post-entreno (cheflab://recipes) con copia de prompt de respaldo.';

  @override
  String get settingsChefLabBtn => 'Buscar comida post-entreno en ChefLab';

  @override
  String get settingsStorageSection => 'Almacenamiento local';

  @override
  String get settingsStorageTitle => 'SQLite Offline-First';

  @override
  String settingsStorageSubtitle(String dbName, int version) {
    return 'Base $dbName · esquema v$version (preferencias, check-ins, ejercicios, rutinas, sesiones, cardio y movilidad)';
  }

  @override
  String chefLabNotInstalled(String prompt) {
    return 'ChefLab no está instalado. Prompt sugerido: \"$prompt\"';
  }

  @override
  String get chefLabCopyPrompt => 'Copiar prompt';

  @override
  String get chefLabPromptCopied =>
      'Prompt post-entreno copiado al portapapeles.';

  @override
  String chefLabFallbackPromptTemplate(int kcal) {
    return 'Receta alta en proteína para post-entreno (~$kcal kcal quemadas)';
  }

  @override
  String get todayEyebrow => 'PANEL DIARIO';

  @override
  String get todayHeadline => 'Recuperación y foco de hoy';

  @override
  String get todayQuickActionsHeader => 'Accesos rápidos de hoy';

  @override
  String get todayCardioRecommendedTitle => 'Cardio suave recomendado';

  @override
  String get todayCardioRecommendedDesc =>
      'Readiness bajo: prioriza caminadora Zona 2 y recuperación.';

  @override
  String get todayCardioRecommendedBtn => 'Registrar cardio suave';

  @override
  String get todayConfigureRoutineTitle =>
      'Configura tu rutina de entrenamiento';

  @override
  String get todayConfigureRoutineDesc =>
      'Genera tu primer plan offline en menos de 30 segundos.';

  @override
  String todayRoutineSummary(int exercises, int minutes) {
    return '$exercises ejercicios · ~$minutes min';
  }

  @override
  String get todayStartSessionBtn => 'Iniciar sesión de hoy';

  @override
  String get todayGenerateOfflineBtn => 'Generar rutina offline';

  @override
  String todayMobilitySummary(int minutes, int steps) {
    return 'Micro-rutina recomendada · $minutes min · $steps pasos';
  }

  @override
  String get todayStartMobilityBtn => 'Iniciar pausa postural';

  @override
  String get todayChefLabTitle => 'Nutrición post-entreno (ChefLab)';

  @override
  String todayChefLabDescActive(int kcal) {
    return 'Hoy estimas $kcal kcal activas · busca recetas altas en proteína.';
  }

  @override
  String get todayChefLabDescDefault =>
      'Encuentra ideas altas en proteína al terminar tu sesión.';

  @override
  String get readinessTitle => 'Semáforo de Readiness';

  @override
  String get readinessPending => 'Sin registrar';

  @override
  String get readinessOptimalLabel => 'Listo para apretar';

  @override
  String get readinessModerateLabel => 'Modo mantenimiento';

  @override
  String get readinessLowLabel => 'Descarga / Recuperación';

  @override
  String get readinessLightOptimal => 'Óptimo';

  @override
  String get readinessLightOptimalSub => '75–100 · Apretar';

  @override
  String get readinessLightModerate => 'Moderado';

  @override
  String get readinessLightModerateSub => '50–74 · Mantener';

  @override
  String get readinessLightLow => 'Descarga';

  @override
  String get readinessLightLowSub => '<50 · Recuperar';

  @override
  String get readinessPendingDesc =>
      'Completa tu check-in matutino para calcular tu nivel de recuperación y adaptar el volumen e intensidad del entrenamiento.';

  @override
  String get readinessOptimalRec =>
      'Tu recuperación está en zona óptima. Aprovecha para buscar sobrecarga progresiva (+2.5% de carga o +1 repetición) en la rutina de hoy.';

  @override
  String get readinessModerateRec =>
      'Recuperación moderada. Mantén tus cargas habituales con técnica limpia o reduce 1 serie en ejercicios compuestos si notas fatiga.';

  @override
  String get readinessLowRec =>
      'Fatiga acumulada o descanso insuficiente. Prioriza cardio suave en caminadora (Zona 2) y completa una micro-rutina de movilidad postural.';

  @override
  String get checkinTitle => 'Check-in matutino';

  @override
  String get checkinStatusCompleted => 'Completado';

  @override
  String get checkinStatusPending => 'Pendiente';

  @override
  String checkinCompletedDesc(String quality) {
    return 'Registro de hoy guardado ($quality★ calidad de sueño). Puedes ajustarlo en cualquier momento.';
  }

  @override
  String get checkinPendingDesc =>
      'Registra horas de sueño, calidad, energía y estrés en 10 segundos para calcular tu readiness.';

  @override
  String get checkinMetricSleep => 'Sueño';

  @override
  String get checkinMetricEnergy => 'Energía';

  @override
  String get checkinMetricStress => 'Estrés';

  @override
  String get checkinUpdateBtn => 'Actualizar check-in de hoy';

  @override
  String get checkinStartBtn => 'Registrar check-in diario';

  @override
  String get checkinSleepHoursLabel => 'Horas de sueño';

  @override
  String get checkinSleepQualityLabel => 'Calidad del sueño';

  @override
  String get checkinSleepQualityLow => 'Mala';

  @override
  String get checkinSleepQualityHigh => 'Excelente';

  @override
  String get checkinEnergyLabel => 'Nivel de energía';

  @override
  String get checkinEnergyLow => 'Baja';

  @override
  String get checkinEnergyHigh => 'A tope';

  @override
  String get checkinStressLabel => 'Nivel de estrés / fatiga';

  @override
  String get checkinStressLow => 'Relajado';

  @override
  String get checkinStressHigh => 'Muy alto';

  @override
  String get checkinSoreMusclesLabel => 'Músculos adoloridos (opcional)';

  @override
  String get checkinNotesLabel => 'Notas (opcional)';

  @override
  String get checkinNotesHint => 'Ej. Dormí cortado o jornada larga en PC';

  @override
  String get checkinSaveBtn => 'Guardar check-in';

  @override
  String get soreNeckUpperBack => 'Cuello / Espalda alta';

  @override
  String get soreLowerBack => 'Zona lumbar';

  @override
  String get soreChest => 'Pecho';

  @override
  String get soreShoulders => 'Hombros';

  @override
  String get soreQuads => 'Cuádriceps';

  @override
  String get soreHamstringsGlutes => 'Femoral / Glúteo';

  @override
  String get soreArmsWrists => 'Brazos / Muñecas';

  @override
  String get workoutEyebrow => 'ENTRENAMIENTO';

  @override
  String get workoutHeadline => 'Sesiones, rutinas y cardio';

  @override
  String get workoutFreeTitle => 'Entreno libre';

  @override
  String get workoutFreeSub => 'Sesión en vivo';

  @override
  String get workoutCardioTitle => 'Registrar Cardio';

  @override
  String get workoutCardioSubDefault => 'Caminadora / MET';

  @override
  String workoutCardioSubRecent(int count) {
    return '$count recientes';
  }

  @override
  String get workoutGenerateTitle => 'Generar rutina';

  @override
  String get workoutGenerateSub => 'Asistente offline';

  @override
  String get workoutManualTitle => 'Crear manual';

  @override
  String get workoutManualSub => 'A tu medida';

  @override
  String get workoutMyRoutinesHeader => 'Mis Rutinas';

  @override
  String get workoutEmptyRoutinesTitle => 'Aún no tienes rutinas guardadas';

  @override
  String get workoutEmptyRoutinesDesc =>
      'Genera un plan balanceado offline en segundos según tus días y equipo, o construye tu propia rutina paso a paso.';

  @override
  String get workoutGeneratePlanBtn => 'Generar plan';

  @override
  String get workoutManualShortBtn => 'Manual';

  @override
  String get workoutBadgeGenerated => 'Generada';

  @override
  String get workoutBadgeManual => 'Manual';

  @override
  String workoutRoutineStats(int exercises, int sets) {
    return '$exercises ejercicios · $sets series semanales';
  }

  @override
  String get workoutRecentSessionsHeader => 'Últimas sesiones';

  @override
  String workoutRecentSessionMeta(
    int sets,
    String volume,
    int minutes,
    int kcal,
  ) {
    return '$sets series · $volume · $minutes min · $kcal kcal';
  }

  @override
  String get workoutCatalogHeader => 'Técnica y catálogo';

  @override
  String get workoutCatalogTitle => 'Catálogo de ejercicios';

  @override
  String workoutCatalogBadge(int count) {
    return '$count ejercicios · Offline';
  }

  @override
  String get workoutCatalogDesc =>
      'Explora técnicas posturales, claves de ejecución, errores comunes y etiquetas de fatiga o cuidado articular por músculo y equipo.';

  @override
  String get workoutCatalogExploreBtn => 'Explorar catálogo completo';

  @override
  String get workoutRenameRoutineTitle => 'Renombrar rutina';

  @override
  String get workoutRoutineNameLabel => 'Nombre de la rutina';

  @override
  String get workoutDeleteRoutineTitle => 'Eliminar rutina';

  @override
  String workoutDeleteRoutineConfirm(String name) {
    return '¿Seguro que quieres eliminar \"$name\"?';
  }

  @override
  String workoutDeleteRoutineConfirmDetail(String name) {
    return '¿Seguro que quieres eliminar \"$name\"? Esta acción no se puede deshacer.';
  }

  @override
  String get catalogSearchHint => 'Buscar ejercicio por nombre...';

  @override
  String get catalogClearSearchTooltip => 'Limpiar búsqueda';

  @override
  String get catalogFilterMuscle => 'Músculo';

  @override
  String get catalogFilterEquipment => 'Equipo';

  @override
  String catalogResultsCount(int count) {
    return '$count resultados';
  }

  @override
  String get catalogClearFilters => 'Limpiar filtros';

  @override
  String get catalogEmptyTitle => 'No encontramos ejercicios con esos filtros';

  @override
  String get catalogEmptyDesc =>
      'Prueba con otro término de búsqueda o restablece los filtros activos.';

  @override
  String get catalogShowAll => 'Mostrar todos';

  @override
  String exerciseFatigueBadge(String level) {
    return 'Fatiga $level';
  }

  @override
  String get detailEyebrow => 'GUÍA DE POSTURA Y TÉCNICA';

  @override
  String get detailPostureCuesTitle => 'Claves posturales';

  @override
  String get detailCommonMistakeTitle => 'Error común a evitar';

  @override
  String get detailWatchVideoBtn => 'Ver video de técnica';

  @override
  String get detailVideoDialogTitle => 'Video de técnica';

  @override
  String detailVideoDialogBody(String name) {
    return 'Abre este enlace en tu navegador para ver la demostración de $name:';
  }

  @override
  String get detailVisualBadge => 'Animación GIF/WebP';

  @override
  String get detailPrimaryMusclePrefix => 'Principal';

  @override
  String get pickerTitle => 'Agregar ejercicio del catálogo';

  @override
  String get pickerSearchHint => 'Buscar ejercicio...';

  @override
  String get pickerAlreadyInDay => 'Ya en este día';

  @override
  String get pickerViewTechniqueTooltip => 'Ver técnica';

  @override
  String get routineDetailDaysHeader => 'Días de entrenamiento';

  @override
  String get routineDetailEmpty =>
      'Esta rutina aún no tiene ejercicios configurados.';

  @override
  String routineDetailDayLabel(int index, String name) {
    return 'Día $index: $name';
  }

  @override
  String routineDetailDayMeta(int exercises, int sets) {
    return '$exercises ejercicios · $sets series';
  }

  @override
  String get routineDetailTapHint =>
      'Toca cualquier ejercicio para abrir su guía visual de postura y técnica.';

  @override
  String routineDetailStartBtn(String dayName) {
    return 'Iniciar entrenamiento · $dayName';
  }

  @override
  String get routineDetailEditTooltip => 'Editar rutina';

  @override
  String routineDetailDaysPerWeek(int count) {
    return '$count días/sem';
  }

  @override
  String routineDetailComplementaryAdded(String exercise, String dayName) {
    return '$exercise agregado a $dayName.';
  }

  @override
  String routineExerciseRest(String time) {
    return 'Descanso $time';
  }

  @override
  String get generatorTitleConfig => 'Generar rutina offline';

  @override
  String get generatorTitlePreview => 'Vista previa de rutina';

  @override
  String get generatorBackTooltip => 'Volver a configuración';

  @override
  String get generatorStep1Badge => 'Paso 1 de 2 · Motor 100% offline';

  @override
  String get generatorStep2Badge => 'Paso 2 de 2 · Revisa y guarda tu plan';

  @override
  String get generatorDaysQuestion => '¿Cuántos días por semana entrenas?';

  @override
  String get generatorSplitFullBody => 'Split automático: Full Body';

  @override
  String get generatorSplitUpperLower => 'Split automático: Torso / Pierna';

  @override
  String get generatorSplitPpl =>
      'Split automático: Push / Pull / Legs + Torso / Pierna';

  @override
  String get generatorTimeTitle => 'Tiempo disponible por sesión';

  @override
  String get generatorTimeDesc =>
      'Ajusta automáticamente el número de ejercicios y series.';

  @override
  String get generatorGoalTitle => 'Objetivo principal';

  @override
  String get generatorGoalDesc =>
      'Define los rangos de repeticiones y tiempos de descanso.';

  @override
  String get generatorEquipmentTitle => 'Equipamiento disponible';

  @override
  String get generatorEquipmentDesc =>
      'Selecciona uno o varios equipos según tu lugar de entrenamiento.';

  @override
  String get generatorPreviewBtn => 'Generar vista previa';

  @override
  String get generatorVariantBtn => 'Variante';

  @override
  String get generatorSaveBtn => 'Guardar rutina';

  @override
  String get builderTitleCreate => 'Crear rutina manual';

  @override
  String get builderTitleEdit => 'Editar rutina';

  @override
  String get builderNameHint => 'Ej. Torso / Pierna personal';

  @override
  String get builderDescLabel => 'Descripción (opcional)';

  @override
  String get builderDescHint => 'Notas o enfoque de la rutina';

  @override
  String get builderGoalLabel => 'Objetivo';

  @override
  String get builderDurationLabel => 'Duración estimada';

  @override
  String builderDaysHeader(int count) {
    return 'Días ($count)';
  }

  @override
  String get builderAddDay => 'Añadir día';

  @override
  String get builderDayNameLabel => 'Nombre del día (ej. Torso A, Pierna B)';

  @override
  String get builderDeleteDayTooltip => 'Eliminar este día';

  @override
  String get builderDayExercisesHeader => 'Ejercicios del día';

  @override
  String get builderReorderHint => 'Arrastra para reordenar';

  @override
  String get builderEmptyDayTitle => 'Sin ejercicios en este día todavía';

  @override
  String get builderEmptyDayDesc =>
      'Agrega ejercicios desde el catálogo para configurar series, reps y descansos.';

  @override
  String get builderAddFromCatalogBtn => 'Agregar ejercicio del catálogo';

  @override
  String get builderSaveChangesBtn => 'Guardar cambios';

  @override
  String get builderValidationNoName => 'Escribe un nombre para tu rutina.';

  @override
  String get builderValidationNoExercises =>
      'Agrega al menos un ejercicio desde el catálogo antes de guardar.';

  @override
  String get builderEditSetsTooltip => 'Ajustar series y reps';

  @override
  String get builderRemoveExerciseTooltip => 'Quitar ejercicio';

  @override
  String get builderPrescriptionSets => 'Series';

  @override
  String get builderPrescriptionRepsLabel =>
      'Repeticiones objetivo (ej. 8-12 o 10)';

  @override
  String get builderPrescriptionRestLabel => 'Descanso (segundos)';

  @override
  String get builderPrescriptionApply => 'Aplicar cambios';

  @override
  String get activeWorkoutCloseTooltip => 'Cerrar sesión';

  @override
  String get activeWorkoutFinishBtn => 'Terminar';

  @override
  String get activeWorkoutFreeEmptyTitle => 'Sesión libre lista para empezar';

  @override
  String get activeWorkoutFreeEmptyDesc =>
      'Agrega ejercicios desde el catálogo para registrar series, ver tu historial fantasma y activar el temporizador de descanso.';

  @override
  String get activeWorkoutAddExerciseBtn => 'Agregar ejercicio';

  @override
  String get activeWorkoutCoachBtn => 'Coach IA';

  @override
  String get activeWorkoutAskCoachTooltip => 'Preguntar al Coach IA';

  @override
  String get activeWorkoutNotesLabel => 'Notas de la sesión (opcional)';

  @override
  String get activeWorkoutNotesHint =>
      'Sensaciones, energía o ajustes para la próxima';

  @override
  String get activeWorkoutNoSetsWarning =>
      'Marca al menos una serie como completada antes de terminar.';

  @override
  String get activeWorkoutRestDoneMsg =>
      'Descanso completado · ¡Listo para la siguiente serie!';

  @override
  String get activeWorkoutExitTitle => '¿Salir de la sesión?';

  @override
  String get activeWorkoutExitBody =>
      'Tienes series registradas en esta sesión. Si sales ahora sin terminar, se perderá el progreso actual.';

  @override
  String get activeWorkoutKeepTraining => 'Seguir entrenando';

  @override
  String get activeWorkoutDiscard => 'Descartar sesión';

  @override
  String activeWorkoutTargetMeta(String reps, int seconds) {
    return 'Objetivo: $reps reps · Descanso ${seconds}s';
  }

  @override
  String get activeWorkoutSwapBtn => 'Cambiar';

  @override
  String get activeWorkoutTechniqueTooltip => 'Ver postura y técnica';

  @override
  String get activeWorkoutColHistory => 'Historial';

  @override
  String get activeWorkoutColWeight => 'kg';

  @override
  String get activeWorkoutColReps => 'Reps';

  @override
  String activeWorkoutGhostPrefix(String weight, int reps) {
    return 'Últ: $weight kg × $reps';
  }

  @override
  String get activeWorkoutAddSetBtn => 'Añadir serie';

  @override
  String get activeWorkoutCompleteSetTooltip => 'Completar serie';

  @override
  String get activeWorkoutUncheckSetTooltip => 'Desmarcar serie';

  @override
  String activeWorkoutSwappedToday(String name) {
    return 'Cambiado a $name solo para hoy.';
  }

  @override
  String activeWorkoutSwappedRoutine(String name) {
    return 'Cambiado a $name y actualizado en la rutina.';
  }

  @override
  String get activeWorkoutComplementaryTitle =>
      'Complementarios para cerrar tu sesión';

  @override
  String activeWorkoutExerciseAdded(String name) {
    return '$name agregado a la sesión.';
  }

  @override
  String get activeWorkoutSummaryTitle => '¡Entrenamiento guardado!';

  @override
  String get activeWorkoutSummaryDuration => 'Duración';

  @override
  String get activeWorkoutSummarySets => 'Series';

  @override
  String get activeWorkoutSummaryVolume => 'Volumen';

  @override
  String get activeWorkoutSummaryCalories => 'Calorías est.';

  @override
  String get restTimerActive => 'Descanso activo';

  @override
  String get restTimerSkip => 'Omitir';

  @override
  String get cardioTitle => 'Cardio y caminadora';

  @override
  String get cardioFormHeader => 'Registrar sesión de cardio';

  @override
  String get cardioDurationLabel => 'Duración (minutos)';

  @override
  String get cardioSpeedLabel => 'Velocidad (km/h)';

  @override
  String get cardioInclineLabel => 'Inclinación (%)';

  @override
  String get cardioDistanceLabel => 'Distancia (km, opc.)';

  @override
  String get cardioStepsLabel => 'Pasos (opc.)';

  @override
  String get cardioCaloriesLabel => 'Calorías estimadas (kcal)';

  @override
  String get cardioCaloriesManual => 'Editado manualmente';

  @override
  String get cardioCaloriesAuto => 'Estimado automático por fórmula MET';

  @override
  String get cardioRecalculate => 'Recalcular';

  @override
  String get cardioNotesLabel => 'Notas (opcional)';

  @override
  String get cardioNotesHint => 'Ej. Zona 2 post-pierna';

  @override
  String get cardioSaveBtn => 'Guardar sesión de cardio';

  @override
  String get cardioInvalidDuration => 'Ingresa una duración válida en minutos.';

  @override
  String cardioSavedMsg(String type, int kcal) {
    return 'Sesión de $type guardada ($kcal kcal est.).';
  }

  @override
  String get cardioRecentHeader => 'Sesiones recientes';

  @override
  String get cardioEmptyHistory =>
      'Aún no hay sesiones de cardio registradas. Guarda tu primera caminata o sesión de caminadora arriba.';

  @override
  String get cardioDeleteTooltip => 'Eliminar sesión';

  @override
  String cardioInclineTag(String value) {
    return '$value% incl.';
  }

  @override
  String cardioStepsTag(int steps) {
    return '$steps pasos';
  }

  @override
  String get swapEyebrow => 'REEMPLAZO EN VIVO · OFFLINE';

  @override
  String swapTitle(String name) {
    return 'Cambiar $name';
  }

  @override
  String get swapTodayOnly => 'Solo para hoy';

  @override
  String get swapUpdateRoutine => 'Actualizar en la rutina';

  @override
  String get swapNoAlternatives =>
      'No encontramos alternativas adicionales con ese criterio.';

  @override
  String get swapAskWhy => '¿Por qué?';

  @override
  String get swapUseReplacement => 'Usar reemplazo';

  @override
  String get complementaryDefaultTitle =>
      'Ejercicios complementarios sugeridos';

  @override
  String get complementaryBadge => 'Equilibrio';

  @override
  String coachSheetTitle(String session) {
    return 'Coach IA · $session';
  }

  @override
  String get coachSheetSubtitle =>
      'Gemini BYOK con respaldo automático offline';

  @override
  String get coachQuickPromptsLabel => 'Consultas rápidas';

  @override
  String get coachQuickPrompt1 =>
      'Solo tengo 30 min hoy y me duele la espalda baja';

  @override
  String get coachQuickPrompt2 => 'Estoy fatigado hoy, ¿cómo adapto la sesión?';

  @override
  String get coachQuickPrompt3 =>
      'Tengo molestia en la muñeca, ¿qué debería cambiar?';

  @override
  String get coachInputLabel => '¿Cómo te sientes o qué necesitas ajustar hoy?';

  @override
  String get coachInputHint =>
      'Ej. Solo tengo 30 min hoy y me duele la espalda baja';

  @override
  String get coachSubmitBtn => 'Preguntar al Coach IA';

  @override
  String get coachSubmittingBtn => 'Consultando...';

  @override
  String get mobilityEyebrow => 'MOVILIDAD POSTURAL';

  @override
  String get mobilityHeadline => 'Micro-rutinas guiadas (5–8 min)';

  @override
  String mobilityWeeklyBadge(int count) {
    return '$count esta sem.';
  }

  @override
  String get mobilityReminderCardTitle => 'Recordatorio diario de pausa';

  @override
  String mobilityReminderScheduled(String time) {
    return 'Programado a las $time (toca para cambiar)';
  }

  @override
  String mobilityReminderOptional(String time) {
    return 'Opcional · toca para elegir hora ($time)';
  }

  @override
  String get mobilityEmptyCategory =>
      'No hay micro-rutinas en esta categoría todavía.';

  @override
  String get mobilityStartGuidedBtn => 'Iniciar sesión guiada';

  @override
  String get mobilityPlayerNoSteps =>
      'Esta micro-rutina no tiene pasos configurados.';

  @override
  String get mobilityPlayerPaused => 'En pausa';

  @override
  String get mobilityPlayerRunning => 'En curso';

  @override
  String get mobilityPlayerRightSide => 'Lado derecho · segunda mitad';

  @override
  String get mobilityPlayerLeftSide =>
      'Lado izquierdo · cambia a mitad del tiempo';

  @override
  String mobilityPlayerNextLabel(String title) {
    return 'Siguiente: $title';
  }

  @override
  String get mobilityPlayerPrev => 'Anterior';

  @override
  String get mobilityPlayerPause => 'Pausa';

  @override
  String get mobilityPlayerResume => 'Reanudar';

  @override
  String get mobilityPlayerNextTooltip => 'Siguiente';

  @override
  String get mobilityPlayerFinishTooltip => 'Finalizar';

  @override
  String get mobilityPlayerDoneTitle => '¡Pausa completada!';

  @override
  String mobilityPlayerDoneBody(String name, int steps, String duration) {
    return 'Completaste \"$name\" ($steps pasos · $duration). Registro guardado en tu historial local.';
  }

  @override
  String get progressEyebrow => 'ANALÍTICAS';

  @override
  String get progressHeadline => 'Volumen, 1RM y recuperación';

  @override
  String get progressRefreshTooltip => 'Actualizar analíticas';

  @override
  String get progressRange7d => '7D';

  @override
  String get progressRange30d => '30D';

  @override
  String get progressRange90d => '90D';

  @override
  String get progressRangeAll => 'Todo';

  @override
  String get progressKpiWorkouts => 'Entrenamientos';

  @override
  String get progressKpiVolume => 'Volumen total';

  @override
  String get progressKpiCardio => 'Cardio';

  @override
  String get progressKpiStreak => 'Racha actual';

  @override
  String progressStreakDays(int days) {
    return '$days d';
  }

  @override
  String get progressConsistencyTitle => 'Consistencia (7D / 30D)';

  @override
  String progressConsistencyStrength(int d7, int d30) {
    return 'Fuerza: $d7 / $d30';
  }

  @override
  String progressConsistencyCardio(int d7, int d30) {
    return 'Cardio: ${d7}m / ${d30}m';
  }

  @override
  String progressConsistencyMobility(int d7, int d30) {
    return 'Movilidad: ${d7}m / ${d30}m';
  }

  @override
  String progressConsistencyCheckins(int d7, int d30) {
    return 'Check-ins: $d7 / $d30';
  }

  @override
  String get progressWeeklyVolumeTitle => 'Volumen semanal';

  @override
  String progressWeeklyVolumePeak(String value) {
    return 'Pico $value kg';
  }

  @override
  String get progressWeeklyVolumeSubtitle =>
      'Suma semanal de peso × repeticiones en sesiones completadas.';

  @override
  String get progressWeeklyVolumeEmpty =>
      'Registra tu primera sesión de fuerza para ver tu tendencia de volumen semanal.';

  @override
  String get progressMuscleTitle => 'Distribución por grupo muscular';

  @override
  String get progressMuscleSubtitle =>
      'Series efectivas y volumen acumulado por músculo principal.';

  @override
  String get progressMuscleEmpty =>
      'Completa series en una sesión para visualizar el balance entre grupos musculares.';

  @override
  String progressMuscleRowMeta(int sets, String volume) {
    return '$sets series · $volume kg';
  }

  @override
  String get progressExerciseTitle => 'Progreso por ejercicio';

  @override
  String progressExercisePrBadge(String value) {
    return 'PR $value';
  }

  @override
  String get progressExerciseLabel => 'Ejercicio';

  @override
  String progressExercisePrDetail(String weight, int reps, String oneRm) {
    return 'PR actual: $weight × $reps · 1RM est. $oneRm';
  }

  @override
  String get progressMetric1Rm => '1RM est. (Epley)';

  @override
  String get progressMetricMaxWeight => 'Peso máximo';

  @override
  String get progressExerciseEmpty =>
      'Registra 2 sesiones de este ejercicio para ver tu curva de progreso.';

  @override
  String progressExerciseSingle(String weight) {
    return 'Tienes 1 sesión registrada ($weight). Registra una segunda sesión para ver tu curva de progreso.';
  }

  @override
  String get progressSleepTitle => 'Sueño y Readiness vs. Rendimiento';

  @override
  String progressSleepAvgBadge(String hours) {
    return '$hours h prom.';
  }

  @override
  String get progressSleepSubtitle =>
      'Volumen promedio levantado en los días que coinciden con tu check-in matutino.';

  @override
  String get progressSleepByReadiness => 'Por Readiness';

  @override
  String get progressSleepByHours => 'Por horas de sueño';

  @override
  String get progressSleepEmpty =>
      'Registra tu check-in matutino en la pestaña Hoy los días que entrenes para descubrir cómo impacta tu descanso en el volumen levantado.';

  @override
  String progressSleepRangeLabel(String range) {
    return 'Sueño $range';
  }

  @override
  String progressSleepPerSession(String volume, int count) {
    return '$volume kg/ses. ($count)';
  }

  @override
  String get progressSleepNoSessions => 'Sin sesiones';

  @override
  String get muscleChest => 'Pecho';

  @override
  String get muscleBack => 'Espalda';

  @override
  String get muscleShoulders => 'Hombro';

  @override
  String get muscleQuads => 'Cuádriceps';

  @override
  String get muscleHamstringsGlutes => 'Femoral / Glúteo';

  @override
  String get muscleBiceps => 'Bíceps';

  @override
  String get muscleTriceps => 'Tríceps';

  @override
  String get muscleCore => 'Core';

  @override
  String get patternHorizontalPush => 'Empuje horizontal';

  @override
  String get patternVerticalPush => 'Empuje vertical';

  @override
  String get patternHorizontalPull => 'Jalón horizontal';

  @override
  String get patternVerticalPull => 'Jalón vertical';

  @override
  String get patternKneeDominant => 'Dominante de rodilla';

  @override
  String get patternHipHinge => 'Bisagra de cadera';

  @override
  String get patternCore => 'Core';

  @override
  String get patternIsolation => 'Aislamiento';

  @override
  String get equipBarbell => 'Barra';

  @override
  String get equipDumbbells => 'Mancuernas';

  @override
  String get equipCable => 'Polea';

  @override
  String get equipMachine => 'Máquina';

  @override
  String get equipBodyweight => 'Peso corporal';

  @override
  String get equipBand => 'Banda';

  @override
  String get equipFullGym => 'Gimnasio completo';

  @override
  String get fatigueLow => 'Bajo';

  @override
  String get fatigueMedium => 'Medio';

  @override
  String get fatigueHigh => 'Alto';

  @override
  String get jointLowBackSafe => 'Cuida zona lumbar';

  @override
  String get jointWristFriendly => 'Amigable con muñecas';

  @override
  String get jointKneeFriendly => 'Amigable con rodillas';

  @override
  String get jointShoulderFriendly => 'Cuida hombros';

  @override
  String get jointElbowFriendly => 'Amigable con codos';

  @override
  String get goalRecomposition => 'Recomposición';

  @override
  String get goalStrength => 'Fuerza';

  @override
  String get goalHypertrophy => 'Hipertrofia';

  @override
  String get goalEndurance => 'Resistencia';

  @override
  String get cardioTreadmill => 'Caminadora';

  @override
  String get cardioWalk => 'Caminata';

  @override
  String get cardioBike => 'Bicicleta';

  @override
  String get cardioElliptical => 'Elíptica';

  @override
  String get cardioOther => 'Otro';

  @override
  String get swapReasonNoEquip => 'Sin equipo';

  @override
  String get swapReasonNoEquipDesc => 'Equipo ocupado o no disponible';

  @override
  String get swapReasonLowerFatigue => 'Menor fatiga';

  @override
  String get swapReasonLowerFatigueDesc =>
      'Fatiga acumulada o baja energía hoy';

  @override
  String get swapReasonLowBack => 'Cuidar espalda';

  @override
  String get swapReasonLowBackDesc => 'Alternativas amigables con zona lumbar';

  @override
  String get swapReasonWrists => 'Cuidar muñecas';

  @override
  String get swapReasonWristsDesc => 'Menor estrés articular en muñecas';

  @override
  String get swapReasonKnees => 'Cuidar rodillas';

  @override
  String get swapReasonKneesDesc => 'Menor carga o impacto sobre rodillas';

  @override
  String get mobilityCatNeckBack => 'Cuello y espalda';

  @override
  String get mobilityCatHips => 'Caderas';

  @override
  String get mobilityCatWrists => 'Muñecas';

  @override
  String get mobilityCatWarmup => 'Calentamiento';

  @override
  String get mobilityCatCooldown => 'Enfriamiento';

  @override
  String get impactLow => 'Bajo impacto';

  @override
  String get impactMedium => 'Impacto medio';

  @override
  String get impactHigh => 'Alto impacto';

  @override
  String get envGym => 'Gym';

  @override
  String get envPark => 'Parque';

  @override
  String get envHome => 'Casa';

  @override
  String get envPool => 'Piscina';

  @override
  String get catalogFilterEnvironment => 'Entorno';

  @override
  String get setTypeNormal => 'Normal';

  @override
  String get setTypeWarmup => 'Calentamiento';

  @override
  String get setTypeDropset => 'Drop set';

  @override
  String get setTypeFailure => 'Al fallo';

  @override
  String get setTypeMyorep => 'Myo-rep';

  @override
  String get setTypePickerTitle => 'Tipo de serie';

  @override
  String get setTypeWarmupNote => 'Excluida de volumen efectivo, 1RM y PRs';

  @override
  String get supersetLinkTooltip => 'Agrupar en superserie';

  @override
  String supersetBadge(String group) {
    return 'Superserie $group';
  }

  @override
  String get supersetNone => 'Sin superserie';

  @override
  String get activeWorkoutTapToFillTooltip =>
      'Toca para rellenar peso y reps anteriores';

  @override
  String get activeWorkoutPlateCalcTooltip => 'Calculadora de discos';

  @override
  String get plateCalcEyebrow => 'CARGA DE BARRA';

  @override
  String get plateCalcTitle => 'Calculadora de discos';

  @override
  String get plateCalcTargetWeight => 'Peso total objetivo (kg)';

  @override
  String get plateCalcBarWeight => 'Peso de la barra';

  @override
  String get plateCalcCustomBar => 'Otro';

  @override
  String get plateCalcCustomBarLabel => 'Barra personalizada (kg)';

  @override
  String get plateCalcPerSideTitle => 'Discos por cada lado';

  @override
  String get plateCalcBarOnly => 'Solo barra — no requiere discos.';

  @override
  String get plateCalcBelowBar =>
      'El peso objetivo es menor al peso de la barra.';

  @override
  String plateCalcAchievable(String weight) {
    return 'Total cargado: $weight kg';
  }

  @override
  String plateCalcRemainderNote(String diff) {
    return 'Carga más cercana con discos de 1.25 kg ($diff kg de diferencia).';
  }

  @override
  String plateCalcApplyBtn(String weight) {
    return 'Aplicar $weight kg a la serie';
  }

  @override
  String get settingsBodyProfileSection =>
      'Perfil corporal y protección articular';

  @override
  String get settingsBodyWeightLabel => 'Peso corporal (kg)';

  @override
  String get settingsHeightLabel => 'Estatura (cm, opcional)';

  @override
  String get settingsSaveProfileBtn => 'Guardar perfil';

  @override
  String get settingsProfileSavedMsg => 'Perfil corporal guardado localmente.';

  @override
  String settingsBmiLabel(String bmi) {
    return 'IMC $bmi';
  }

  @override
  String get settingsJointSafeTitle =>
      'Modo bajo impacto / protección articular';

  @override
  String get settingsJointSafeSubtitle =>
      'Prioriza ejercicios de bajo impacto y advierte sobre alta presión en rodillas.';

  @override
  String get settingsJointSafeAutoNote =>
      'Activado automáticamente por IMC ≥ 30: prioriza máquina controlada, bici, elíptica o piscina.';

  @override
  String get generatorEnvironmentTitle => 'Entorno de entrenamiento';

  @override
  String get generatorEnvironmentDesc =>
      'Filtra ejercicios por Gym, Parque, Casa o Piscina (acuáticos de bajo impacto).';

  @override
  String get generatorJointSafeTitle => 'Protección articular / bajo impacto';

  @override
  String get generatorJointSafeDesc =>
      'Evita movimientos de alta presión en rodillas y prioriza opciones controladas o acuáticas.';

  @override
  String get swapJointSafeBanner =>
      'Protección articular activa: evitando alta presión en rodillas. Priorizamos bajo impacto, máquina o piscina.';

  @override
  String progressionIncreaseWeightChip(String weight, int reps) {
    return 'Hoy: $weight kg × $reps';
  }

  @override
  String progressionIncreaseRepsChip(String weight) {
    return 'Mantén $weight kg · busca +1 rep';
  }

  @override
  String progressionMiniDeloadChip(String weight, int reps) {
    return 'Mini-descarga: $weight kg × $reps (-1 serie)';
  }

  @override
  String progressionMesocycleDeloadChip(
    String weight,
    int reps,
    int setsDelta,
  ) {
    return 'Descarga: $weight kg × $reps ($setsDelta series)';
  }

  @override
  String progressionAppliedMsg(String weight, int reps) {
    return 'Objetivo aplicado: $weight kg × $reps';
  }

  @override
  String get progressionApplyTooltip =>
      'Toca para aplicar el objetivo de hoy a las series pendientes';

  @override
  String get setRirSectionTitle => 'Esfuerzo (RIR / RPE)';

  @override
  String get setRirNone => 'Sin RIR';

  @override
  String setRirLabel(int rir) {
    return 'RIR $rir';
  }

  @override
  String setRirOption(int rir, int rpe) {
    return 'RIR $rir · RPE $rpe';
  }

  @override
  String get mesocycleSectionTitle => 'Mesociclo activo';

  @override
  String get mesocycleEmptyTitle => 'Sin mesociclo activo';

  @override
  String get mesocycleEmptyDesc =>
      'Planifica un bloque de 4–6 semanas con semana de descarga automática para controlar la fatiga.';

  @override
  String get mesocycleCreateBtn => 'Crear mesociclo';

  @override
  String mesocycleWeekProgress(int current, int total) {
    return 'Semana $current de $total';
  }

  @override
  String get mesocyclePhaseAccumulation => 'Fase de acumulación';

  @override
  String get mesocyclePhaseDeload => 'Descarga';

  @override
  String get mesocyclePhasePaused => 'Pausado';

  @override
  String mesocycleDeloadBanner(int current, int total) {
    return 'Semana de descarga ($current/$total): carga (~12.5%) y series efectivas reducidas automáticamente para disipar fatiga.';
  }

  @override
  String get mesocycleAdvanceWeekBtn => 'Siguiente semana';

  @override
  String get mesocyclePauseBtn => 'Pausar';

  @override
  String get mesocycleResumeBtn => 'Reanudar';

  @override
  String get mesocycleRestartBtn => 'Reiniciar';

  @override
  String get mesocycleDialogTitle => 'Configurar mesociclo';

  @override
  String get mesocycleNameLabel => 'Nombre del mesociclo';

  @override
  String get mesocycleDefaultName => 'Bloque de Hipertrofia';

  @override
  String get mesocycleWeeksLabel => 'Duración (semanas)';

  @override
  String get mesocycleIncludeDeloadLabel =>
      'Incluir semana de descarga al final';

  @override
  String get mesocycleNotesLabel => 'Notas (opcional)';

  @override
  String get bodyMapTitle => 'Mapa de recuperación muscular';

  @override
  String get bodyMapSubtitle =>
      'Toca cualquier músculo para ver recuperación, series (7 días) y ejercicios recomendados.';

  @override
  String get bodyMapFrontView => 'Frente';

  @override
  String get bodyMapBackView => 'Espalda';

  @override
  String get bodyMapStatusFresh => 'Fresco';

  @override
  String get bodyMapStatusRecovering => 'En recuperación';

  @override
  String get bodyMapStatusFatigued => 'Fatigado';

  @override
  String bodyMapRecoveryPercent(int percent) {
    return '$percent% recuperado';
  }

  @override
  String bodyMapLastTrained(String when) {
    return 'Última vez: $when';
  }

  @override
  String get bodyMapNeverTrained => 'Sin entrenar recientemente';

  @override
  String bodyMapHoursAgo(int hours) {
    return 'Hace $hours h';
  }

  @override
  String bodyMapDaysAgo(int days) {
    return 'Hace $days d';
  }

  @override
  String bodyMapWeeklySets(int sets) {
    return '$sets series efectivas (últimos 7d)';
  }

  @override
  String get bodyMapSoreTag => 'Marcado con dolor en check-in matutino';

  @override
  String bodyMapViewExercisesBtn(String muscle) {
    return 'Ver ejercicios de $muscle';
  }

  @override
  String get bodyMapLowImpactApplied =>
      'Filtro de bajo impacto aplicado automáticamente';

  @override
  String get bodyZoneChest => 'Pecho';

  @override
  String get bodyZoneBack => 'Espalda';

  @override
  String get bodyZoneShoulders => 'Hombros';

  @override
  String get bodyZoneBiceps => 'Bíceps';

  @override
  String get bodyZoneTriceps => 'Tríceps';

  @override
  String get bodyZoneForearms => 'Antebrazos';

  @override
  String get bodyZoneCore => 'Core';

  @override
  String get bodyZoneQuads => 'Cuádriceps';

  @override
  String get bodyZoneHamstrings => 'Isquiotibiales';

  @override
  String get bodyZoneGlutes => 'Glúteos';

  @override
  String get bodyZoneCalves => 'Gemelos';

  @override
  String todayBodyMapSummary(int fresh, int recovering, int fatigued) {
    return 'Mapa muscular: $fresh frescos · $recovering recuperando · $fatigued fatigados';
  }

  @override
  String get visualGuidePhaseStart => 'Fase 1 · Inicio';

  @override
  String get visualGuidePhaseExecution => 'Fase 2 · Ejecución';

  @override
  String get visualGuidePause => 'Pausar';

  @override
  String get visualGuideResume => 'Reanudar';

  @override
  String visualGuideSpeed(String speed) {
    return 'Velocidad $speed';
  }

  @override
  String get visualGuideOfflineLabel => 'Guía vectorial offline';

  @override
  String get workoutScanPhotoTitle => 'Escanear rutina / máquinas (Foto)';

  @override
  String get workoutScanPhotoSub => 'OCR offline para parques y rutinas';

  @override
  String get scannerTitle => 'Escáner de rutinas por foto';

  @override
  String get scannerStep1Badge => 'PASO 1 · FOTO O TEXTO';

  @override
  String get scannerStep2Badge => 'PASO 2 · REVISAR DETECTADOS';

  @override
  String get scannerIntroTitle =>
      'Convierte carteles de parque o rutinas en un plan listo';

  @override
  String get scannerIntroDesc =>
      'Toma una foto de un cartel biosaludable, máquinas de gimnasio o rutina impresa. El OCR offline mapea todo a tu catálogo FormLab.';

  @override
  String get scannerCameraBtn => 'Tomar foto';

  @override
  String get scannerGalleryBtn => 'Elegir de galería';

  @override
  String get scannerPasteBtn => 'Pegar o escribir texto manualmente';

  @override
  String get scannerPasteHint =>
      'Ejemplo: ELÍPTICA, MARCHA, PIERNAS, BRAZOS, POTRO, BARRAS';

  @override
  String get scannerAnalyzeTextBtn => 'Analizar texto';

  @override
  String get scannerProcessing => 'Extrayendo texto offline...';

  @override
  String get scannerPermissionError =>
      'Se denegó el permiso de cámara o galería. Puedes reintentar o pegar el texto manualmente abajo.';

  @override
  String get scannerNoTextError =>
      'No se detectó texto legible en la foto. Intenta con mejor luz o pega el texto manualmente.';

  @override
  String get scannerNoMatchesError =>
      'Se leyó texto, pero no se reconocieron máquinas ni ejercicios. Edita o pega nombres más claros.';

  @override
  String scannerDetectedEnv(String env) {
    return 'Entorno: $env';
  }

  @override
  String get scannerCardioSectionTitle => 'Equipos de cardio detectados';

  @override
  String get scannerCardioSectionDesc => 'Separados para tu módulo de Cardio:';

  @override
  String get scannerLogCardioBtn => 'Registrar cardio';

  @override
  String scannerExercisesSectionTitle(int count) {
    return 'Ejercicios detectados ($count)';
  }

  @override
  String scannerDetectedTag(String raw) {
    return 'Detectado: \"$raw\"';
  }

  @override
  String get scannerJointSafeAdjusted => 'Adaptado a bajo impacto';

  @override
  String get scannerSwapExerciseBtn => 'Cambiar';

  @override
  String get scannerDefaultWeightLabel => 'Peso inicial';

  @override
  String get scannerCreateRoutineBtn => 'Crear rutina';

  @override
  String get scannerRoutineCreatedMsg =>
      '¡Rutina escaneada guardada y lista para entrenar!';

  @override
  String get scannerRetryBtn => 'Escanear otra foto';

  @override
  String scannerDefaultRoutineName(String env) {
    return '$env · Rutina escaneada';
  }

  @override
  String get drawerSubtitle => 'Entreno Adaptativo · Offline-First';

  @override
  String get drawerSettingsHeader => 'Submenú de Ajustes';

  @override
  String get settingsCategoryAll => 'Todo';

  @override
  String get settingsCategoryAppearance => 'Apariencia e idioma';

  @override
  String get settingsCategoryProfile => 'Perfil y seguridad articular';

  @override
  String get settingsCategoryTraining => 'Entrenamiento y mesociclos';

  @override
  String get settingsCategoryIntegrations => 'Integraciones y Wearables';

  @override
  String get settingsLoadIncrementsTitle => 'Incrementos de carga por defecto';

  @override
  String get settingsLoadIncrementsSubtitle =>
      'Barra y compuestos: +2.5 kg · Mancuernas y aislados: +1.25 kg (usados por doble progresión).';

  @override
  String get settingsHealthConnectSyncBtn => 'Sincronizar Health Connect ahora';

  @override
  String get settingsHealthConnectSyncing => 'Sincronizando biométricos...';

  @override
  String get healthConnectSyncedBadge => 'Sincronizado con Health Connect';

  @override
  String healthConnectBiometricsSummary(String sleep, String rhr, String hrv) {
    return 'Sueño $sleep · RHR $rhr · HRV $hrv';
  }

  @override
  String get healthConnectUnavailableMsg =>
      'Health Connect no está instalado o no está disponible en este dispositivo. El check-in manual sigue activo.';

  @override
  String get healthConnectDeniedMsg =>
      'No se otorgaron permisos de Health Connect. Puedes continuar con el check-in manual.';

  @override
  String get healthConnectNoDataMsg =>
      'Conectado a Health Connect, pero no hay registros de sueño/RHR/HRV en las últimas 24 h.';

  @override
  String get healthConnectSyncedMsg =>
      'Biométricos sincronizados desde Health Connect y listos para el check-in de hoy.';

  @override
  String get checkinHealthConnectEditNote =>
      'Pre-llenado desde Health Connect. Puedes ajustar cualquier valor manualmente.';

  @override
  String get settingsWearOsTitle => 'App compañera Wear OS';

  @override
  String get settingsWearOsDesc =>
      'Módulo ligero de reloj (wear_os/) con contrato WearSyncPayload JSON vía Wear Data Layer API.';

  @override
  String get settingsWearOsCheckBtn => 'Comprobar conexión del reloj';

  @override
  String get settingsWearOsConnectedMsg =>
      'Reloj Wear OS conectado y listo para recibir sesiones activas.';

  @override
  String get settingsWearOsDisconnectedMsg =>
      'No hay un reloj Wear OS conectado ahora. El puente Data Layer (com.zonocapensis.formlab/wear_sync) está listo.';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get settingsGeminiTestBtn => 'Prueba';

  @override
  String get settingsGeminiTestingBtn => 'Probando...';

  @override
  String settingsGeminiTestSuccess(String model) {
    return 'Conexión exitosa con Gemini · Modelo: $model';
  }

  @override
  String get settingsGeminiTestMissingKey =>
      'Ingresa una API Key de Gemini primero para probar la conexión.';

  @override
  String settingsGeminiTestErrorHttp(int code, String reason) {
    return 'Error HTTP $code: $reason';
  }

  @override
  String settingsGeminiTestErrorNetwork(String reason) {
    return 'Error de conexión: $reason';
  }

  @override
  String get settingsGeminiModelLabel => 'Modelo de Gemini activo';

  @override
  String get settingsGeminiModelHint =>
      'Pulsa Prueba para detectar los modelos disponibles en tu cuenta.';

  @override
  String settingsGeminiModelSavedMsg(String model) {
    return 'Modelo de Gemini actualizado: $model';
  }

  @override
  String get trainingGoalLabel => 'Objetivo físico';

  @override
  String get trainingGoalFatLoss => 'Pérdida de grasa';

  @override
  String get trainingGoalRecomposition => 'Recomposición';

  @override
  String get trainingGoalMuscleGain => 'Ganancia muscular';

  @override
  String get trainingGoalMaintenance => 'Mantenimiento';

  @override
  String get muscleLevelLabel => 'Base muscular / nivel';

  @override
  String get muscleLevelBeginner => 'Principiante';

  @override
  String get muscleLevelIntermediate => 'Intermedio';

  @override
  String get muscleLevelAdvanced => 'Avanzado';

  @override
  String get bodyFatLabel => '% de grasa corporal (opcional)';

  @override
  String get bodyCompSelfLabel => 'Composición corporal (si no sabes tu %)';

  @override
  String get bodyCompLeanAthletic => 'Definido / Atlético';

  @override
  String get bodyCompAverage => 'Promedio';

  @override
  String get bodyCompHighFat => 'Alto % de grasa / Sobrepeso';

  @override
  String get macrolabImportProfileBtn => 'Importar perfil desde MacroLab';

  @override
  String get macrolabImportDialogTitle => 'Importar perfil de MacroLab';

  @override
  String get macrolabImportDialogDesc =>
      'Pega el JSON de MacroLab o un enlace formlab://profile?... para sincronizar peso, altura, % de grasa, objetivo y base muscular.';

  @override
  String get macrolabImportApplyBtn => 'Importar y aplicar';

  @override
  String get macrolabImportInvalidMsg =>
      'No se pudo leer el JSON de MacroLab ni el enlace formlab://profile. Revisa el formato e intenta de nuevo.';

  @override
  String get macrolabImportSuccessMsg =>
      'Perfil sincronizado desde MacroLab y recomendaciones actualizadas.';

  @override
  String get macrolabImportNewerLocalTitle => 'El perfil local es más reciente';

  @override
  String get macrolabImportNewerLocalDesc =>
      'Tu perfil local en FormLab se actualizó más recientemente que este registro de MacroLab. ¿Deseas sobrescribirlo de todos modos?';

  @override
  String get macrolabImportOverwriteBtn => 'Sobrescribir';

  @override
  String get macrolabImportKeepLocalBtn => 'Conservar local';

  @override
  String macrolabLastSyncLabel(String timestamp) {
    return 'Última sincronización MacroLab: $timestamp';
  }

  @override
  String get macrolabDeepLinkIncomingTitle =>
      '¿Sincronizar perfil desde MacroLab?';

  @override
  String get profileStrategyLowImpact => 'Bajo impacto articular';

  @override
  String get profileStrategyRecomp =>
      'Compuestos controlados · descansos 60–90 s';

  @override
  String get profileStrategyHypertrophy =>
      'Compuestos pesados y sobrecarga progresiva';

  @override
  String get profileStrategyStandard => 'Plan estándar equilibrado';

  @override
  String profileAdaptedFromMacroLabBanner(String goal, String strategy) {
    return 'Adaptado a tu perfil de MacroLab: $goal · $strategy';
  }

  @override
  String profileAdaptedBanner(String goal, String strategy) {
    return 'Adaptado a tu perfil: $goal · $strategy';
  }

  @override
  String get profileHighBmiMuscularNote =>
      'IMC alto con composición atlética/muscular detectada: compuestos pesados habilitados (sin penalización forzada de bajo impacto).';

  @override
  String get profileLowImpactCardioHint =>
      'Cardio sugerido de bajo impacto: elíptica, marcha, bicicleta o piscina.';

  @override
  String get catalogProfileLowImpactHint =>
      'Tu perfil recomienda bajo impacto articular';

  @override
  String get workoutDraftTitle => 'Tienes una sesión sin finalizar';

  @override
  String workoutDraftSubtitle(
    String dayName,
    int completedSets,
    int exercises,
  ) {
    return '$dayName · $completedSets series registradas · $exercises ejercicios';
  }

  @override
  String get workoutDraftResumeBtn => 'Reanudar';

  @override
  String get workoutDraftDiscardBtn => 'Descartar';

  @override
  String get workoutDraftLaterBtn => 'Más tarde';

  @override
  String workoutDraftDiscardConfirm(String dayName) {
    return '¿Descartar tu sesión sin finalizar \"$dayName\"? Se eliminará el progreso guardado en borrador.';
  }

  @override
  String get customExerciseCreateBtn => 'Crear ejercicio';

  @override
  String get customExerciseEditTitle => 'Editar ejercicio personalizado';

  @override
  String get customExerciseCreateTitle => 'Nuevo ejercicio personalizado';

  @override
  String get customExerciseNameLabel => 'Nombre del ejercicio';

  @override
  String get customExerciseNameRequired =>
      'Ingresa un nombre para el ejercicio';

  @override
  String get customExercisePrimaryMuscle => 'Músculo principal';

  @override
  String get customExerciseSecondaryMuscles =>
      'Músculos secundarios (opcional)';

  @override
  String get customExerciseEquipment => 'Equipamiento';

  @override
  String get customExerciseEnvironment => 'Entorno';

  @override
  String get customExerciseImpact => 'Nivel de impacto articular';

  @override
  String get customExerciseBadge => 'Propio';

  @override
  String get customExerciseSavedMsg => 'Ejercicio personalizado guardado.';

  @override
  String get customExerciseDeletedMsg => 'Ejercicio personalizado eliminado.';

  @override
  String get customExerciseDeleteInUseMsg =>
      'No se puede eliminar porque está en uso en rutinas o sesiones guardadas.';

  @override
  String customExerciseDeleteConfirm(String name) {
    return '¿Eliminar el ejercicio personalizado \"$name\"?';
  }

  @override
  String get settingsWeightUnitTitle => 'Unidad de peso';

  @override
  String get settingsWeightUnitSubtitle =>
      'Muestra pesos en kg o lb (almacenamiento interno siempre en kg para integridad de datos).';

  @override
  String get settingsWakelockTitle => 'Mantener pantalla encendida al entrenar';

  @override
  String get settingsWakelockSubtitle =>
      'Evita que se apague la pantalla durante una sesión activa.';

  @override
  String get settingsRestNotifTitle =>
      'Avisos de fin de descanso en segundo plano';

  @override
  String get settingsRestNotifSubtitle =>
      'Programa una notificación local al finalizar el descanso (permiso Android 13+).';

  @override
  String get restNotifTitle => '¡Descanso terminado!';

  @override
  String restNotifBody(String exercise) {
    return 'Hora de tu siguiente serie de $exercise.';
  }

  @override
  String get settingsBackupSection => 'Datos y respaldos';

  @override
  String get settingsBackupDesc =>
      'Exporta o restaura tus rutinas, sesiones, check-ins, mesociclos y ejercicios propios. La API key de Gemini nunca se incluye.';

  @override
  String get settingsBackupExportJsonBtn => 'Exportar respaldo completo (JSON)';

  @override
  String get settingsBackupRestoreJsonBtn => 'Restaurar respaldo (JSON)';

  @override
  String get settingsBackupExportCsvBtn => 'Exportar entrenamientos (CSV)';

  @override
  String get settingsBackupExportedMsg =>
      'Respaldo listo para guardar o compartir.';

  @override
  String get settingsBackupCsvExportedMsg =>
      'CSV de entrenamientos listo para abrir en Excel o Sheets.';

  @override
  String get settingsBackupRestoreDialogTitle =>
      'Restaurar respaldo de FormLab';

  @override
  String get settingsBackupRestorePickFileBtn => 'Elegir archivo .json';

  @override
  String get settingsBackupRestoreOrPaste =>
      'O pega el JSON de respaldo abajo:';

  @override
  String get settingsBackupRestoreInvalidMsg =>
      'Archivo JSON de respaldo de FormLab no válido.';

  @override
  String get settingsBackupRestorePreviewTitle => 'Confirmar restauración';

  @override
  String settingsBackupRestorePreviewSummary(
    int routines,
    int sessions,
    int sets,
    int checkins,
    int mesocycles,
    int customExercises,
  ) {
    return 'Se encontraron $routines rutinas, $sessions sesiones ($sets series), $checkins check-ins, $mesocycles mesociclos y $customExercises ejercicios propios. Los registros existentes se conservan.';
  }

  @override
  String get settingsBackupRestoreConfirmBtn => 'Restaurar y fusionar';

  @override
  String settingsBackupRestoreSuccessMsg(
    int routines,
    int sessions,
    int customExercises,
  ) {
    return 'Respaldo restaurado: +$routines rutinas, +$sessions sesiones, +$customExercises ejercicios propios.';
  }

  @override
  String get medicalDisclaimerTitle => 'Aviso de salud y seguridad';

  @override
  String get medicalDisclaimerBody =>
      'Las recomendaciones de entrenamiento, bajo impacto articular y del Coach IA son solo informativas y no sustituyen el diagnóstico ni la asesoría médica o fisioterapéutica profesional.';

  @override
  String get equipKettlebell => 'Kettlebell';

  @override
  String get patternLowImpactCardio => 'Cardio bajo impacto';

  @override
  String get difficultyBeginner => 'Principiante';

  @override
  String get difficultyIntermediate => 'Intermedio';

  @override
  String get difficultyAdvanced => 'Avanzado';

  @override
  String get detailMusclesTitle => 'Músculos implicados';

  @override
  String get detailPrimaryMuscleLabel => 'Principal';

  @override
  String get detailSecondaryMusclesLabel => 'Secundarios';

  @override
  String get settingsBackupPhotosLocalNote =>
      'Las medidas corporales sí se incluyen en el respaldo JSON; las fotos privadas permanecen únicamente en el almacenamiento interno de este dispositivo.';

  @override
  String get bodyTrackingSectionTitle => 'Medidas y progreso corporal';

  @override
  String get bodyTrackingSectionSubtitle =>
      'Registro objetivo y privado almacenado solo en tu dispositivo.';

  @override
  String get bodyTrackingTabMeasurements => 'Medidas';

  @override
  String get bodyTrackingTabPhotos => 'Fotos privadas';

  @override
  String get bodyMeasurementAddBtn => 'Registrar medidas';

  @override
  String get bodyMeasurementFormTitle => 'Registrar medidas corporales';

  @override
  String get bodyMeasurementFormOptionalHint =>
      'Todos los campos son opcionales. Completa solo los que desees registrar.';

  @override
  String get bodyMeasurementAtLeastOneError =>
      'Ingresa al menos una medida o nota antes de guardar.';

  @override
  String get bodyMeasurementSavedMsg => 'Medidas corporales guardadas.';

  @override
  String get bodyMeasurementTrendMetricLabel => 'Medida a graficar';

  @override
  String get bodyMeasurementChartEmpty =>
      'Registra al menos dos fechas con esta medida para ver su tendencia cronológica.';

  @override
  String bodyMeasurementChartSingle(String value) {
    return 'Registro actual: $value. Añade otra fecha para ver la curva de tendencia.';
  }

  @override
  String get bodyMeasurementHistoryTitle => 'Historial cronológico';

  @override
  String get bodyMeasurementHistoryEmpty =>
      'Aún no hay medidas corporales registradas.';

  @override
  String get bodyMeasurementNotesLabel => 'Notas (opcional)';

  @override
  String get bodyMeasurementDeleteTitle => 'Eliminar registro';

  @override
  String bodyMeasurementDeleteConfirm(String date) {
    return '¿Eliminar el registro de medidas del $date?';
  }

  @override
  String get bodyMetricWeight => 'Peso';

  @override
  String get bodyMetricBodyFat => 'Grasa corporal';

  @override
  String get bodyMetricWaist => 'Cintura';

  @override
  String get bodyMetricChest => 'Pecho';

  @override
  String get bodyMetricArmLeft => 'Brazo izq.';

  @override
  String get bodyMetricArmRight => 'Brazo der.';

  @override
  String get bodyMetricThighLeft => 'Muslo izq.';

  @override
  String get bodyMetricThighRight => 'Muslo der.';

  @override
  String get bodyMetricHip => 'Cadera';

  @override
  String get bodyMetricNeck => 'Cuello';

  @override
  String get bodyPhotoPrivacyNote =>
      'Tus fotos se guardan exclusivamente en la carpeta privada interna de FormLab (nunca en la galería pública ni en servidores o IA).';

  @override
  String get bodyPhotoAngleFront => 'Frente';

  @override
  String get bodyPhotoAngleSide => 'Perfil';

  @override
  String get bodyPhotoAngleBack => 'Espalda';

  @override
  String get bodyPhotoTakeBtn => 'Tomar foto';

  @override
  String get bodyPhotoGalleryBtn => 'Galería';

  @override
  String bodyPhotoEmptyAngle(String angle) {
    return 'No hay fotos guardadas para el ángulo $angle.';
  }

  @override
  String get bodyPhotoCompareTitle => 'Comparación lado a lado';

  @override
  String get bodyPhotoDateALabel => 'Fecha A';

  @override
  String get bodyPhotoDateBLabel => 'Fecha B';

  @override
  String get bodyPhotoNeedTwoHint =>
      'Añade otra foto en este ángulo para habilitar la comparación lado a lado.';

  @override
  String bodyPhotoSavedListTitle(int count) {
    return 'Fotos guardadas ($count)';
  }

  @override
  String get bodyPhotoSavedMsg => 'Foto guardada en almacenamiento privado.';

  @override
  String get bodyPhotoDeletedMsg => 'Foto eliminada del dispositivo.';

  @override
  String get bodyPhotoDeleteTitle => 'Eliminar foto privada';

  @override
  String get bodyPhotoDeleteConfirm =>
      'Se eliminará tanto el registro como el archivo físico en el dispositivo. ¿Continuar?';

  @override
  String get bodyPhotoPermissionError =>
      'No se pudo acceder a la cámara o galería.';

  @override
  String get settingsBackupImportExternalCsvBtn =>
      'Importar desde Hevy / Strong (CSV)';

  @override
  String get csvImportInvalidMsg =>
      'No se reconoció un archivo CSV válido de Hevy o Strong.';

  @override
  String get csvImportPreviewTitle => 'Vista previa de importación';

  @override
  String csvImportSourceBadge(String source) {
    return 'Origen detectado: $source';
  }

  @override
  String csvImportStatSessions(int count) {
    return '$count sesiones';
  }

  @override
  String csvImportStatSets(int count) {
    return '$count series';
  }

  @override
  String csvImportStatMatched(int count) {
    return '$count emparejados';
  }

  @override
  String csvImportStatNew(int count) {
    return '$count nuevos';
  }

  @override
  String csvImportDateRange(String range) {
    return 'Rango de fechas: $range';
  }

  @override
  String get csvImportWeightUnitTitle => 'Unidad de peso del archivo CSV';

  @override
  String csvImportWeightUnitAutoHint(String unit) {
    return 'Detectada automáticamente en la cabecera ($unit). Puedes cambiarla si es necesario.';
  }

  @override
  String get csvImportWeightUnitManualHint =>
      'El archivo no especifica unidad en la cabecera. Elige cómo interpretar los pesos.';

  @override
  String csvImportExercisesHeader(int count) {
    return 'Emparejamiento de ejercicios ($count)';
  }

  @override
  String get csvImportBadgeMatched => 'Emparejado';

  @override
  String get csvImportBadgeNewCustom => 'Nuevo propio';

  @override
  String csvImportLinkedTarget(String name) {
    return 'Vinculado a: $name';
  }

  @override
  String get csvImportWillCreateCustom =>
      'Se creará automáticamente como ejercicio personalizado.';

  @override
  String get csvImportLinkBtn => 'Vincular';

  @override
  String get csvImportMakeCustomBtn => 'Crear propio';

  @override
  String csvImportConfirmBtn(int count) {
    return 'Importar $count sesiones';
  }

  @override
  String csvImportSuccessMsg(int sessions, int sets) {
    return 'Historial importado: $sessions sesiones ($sets series).';
  }

  @override
  String csvImportSuccessWithSkippedMsg(int sessions, int sets, int skipped) {
    return 'Importadas $sessions sesiones ($sets series). $skipped duplicadas omitidas.';
  }

  @override
  String get presetProgramsTitle => 'Programas prediseñados';

  @override
  String get presetProgramsSubtitle =>
      'Planes estructurados con doble progresión, RIR y semana de descarga automática.';

  @override
  String get presetProgramsBtn => 'Programas prediseñados';

  @override
  String get presetProgramsBtnSub =>
      'Full Body, Upper/Lower, PPL y Bajo impacto';

  @override
  String presetProgramActiveBadge(int current, int total, String name) {
    return 'Semana $current de $total · $name';
  }

  @override
  String get presetProgramDeloadShort => 'Descarga';

  @override
  String get presetProgramActiveTag => 'Programa activo';

  @override
  String presetProgramWeeksBadge(int weeks) {
    return '$weeks semanas';
  }

  @override
  String presetProgramDaysBadge(int days) {
    return '$days días/sem';
  }

  @override
  String get presetProgramDeloadBadge => 'Semana de descarga';

  @override
  String get presetProgramLowImpactBadge => 'Bajo impacto';

  @override
  String get presetProgramPreviewBtn => 'Ver programa y activar';

  @override
  String get presetProgramProgressionTitle => 'Estructura de progresión';

  @override
  String get presetProgramJointSafeBanner =>
      'Tu perfil recomienda protección articular. Al previsualizar cualquier programa te ofreceremos adaptar automáticamente los ejercicios de mayor impacto.';

  @override
  String get presetProgramJointSafeToggleTitle =>
      'Sustituir ejercicios de alto impacto';

  @override
  String presetProgramJointSafeToggleSubProfile(int count) {
    return 'Recomendado por tu perfil corporal o modo de bajo impacto ($count ajustes).';
  }

  @override
  String presetProgramJointSafeToggleSubDefault(int count) {
    return 'Usa equivalencias biomecánicas de bajo impacto ($count ejercicios adaptables).';
  }

  @override
  String presetProgramSwapsAppliedTitle(int count) {
    return 'Sustituciones de bajo impacto ($count)';
  }

  @override
  String presetProgramDaysHeader(int days) {
    return 'Plan semanal ($days días)';
  }

  @override
  String presetProgramSetsRepsMeta(int sets, String reps, int rir, int rest) {
    return '$sets series × $reps reps · RIR $rir · ${rest}s';
  }

  @override
  String get presetProgramSwappedChip => 'Adaptado';

  @override
  String get presetProgramActivateBtn => 'Activar programa';

  @override
  String get presetProgramActivatingBtn => 'Activando...';

  @override
  String presetProgramActivatedMsg(String name) {
    return 'Programa \"$name\" activado: rutina y mesociclo configurados.';
  }

  @override
  String presetProgramActivatedWithSwapsMsg(String name, int swaps) {
    return 'Programa \"$name\" activado con $swaps sustituciones de bajo impacto.';
  }

  @override
  String get weeklyAiTitle => 'Análisis semanal con IA';

  @override
  String get weeklyAiSubtitle =>
      'Interpreta tu volumen, recuperación, PRs y estancamientos de los últimos 7 días.';

  @override
  String get weeklyAiNoKeyDesc =>
      'Configura tu API Key personal de Gemini en Ajustes para recibir un análisis semanal estructurado con tus métricas locales (sin enviar fotos ni datos personales).';

  @override
  String get weeklyAiOpenSettingsBtn => 'Ir a Ajustes → Coach IA';

  @override
  String get weeklyAiGenerateBtn => 'Generar análisis semanal';

  @override
  String get weeklyAiRefreshBtn => 'Actualizar análisis';

  @override
  String get weeklyAiGeneratingBtn => 'Analizando semana...';

  @override
  String get weeklyAiPreviewDataBtn => 'Ver datos enviados';

  @override
  String get weeklyAiPreviewTitle => 'Datos que se enviarán a Gemini';

  @override
  String get weeklyAiPreviewPrivacyNote =>
      'Solo se envía este resumen anónimo de métricas de entrenamiento y recuperación. Nunca se incluyen fotos privadas, nombres, correos, notas personales ni claves API.';

  @override
  String weeklyAiCachedMeta(String model, String date) {
    return 'Guardado localmente · $model · $date';
  }

  @override
  String get weeklyAiEmptyHint =>
      'Pulsa el botón para analizar tus últimos 7 días. El resultado se guarda localmente para no gastar tokens al volver.';

  @override
  String get weeklyAiNoWorkoutsHint =>
      'No hay sesiones de fuerza registradas en los últimos 7 días; el análisis se enfocará en recuperación y reinicio gradual.';

  @override
  String get weeklyAiBlock1Title => '1. Resumen de la semana';

  @override
  String get weeklyAiBlock2Title => '2. Puntos de atención / Estancamientos';

  @override
  String get weeklyAiBlock3Title => '3. Ajustes sugeridos';

  @override
  String get weeklyAiBlock4Title => '4. Enfoque para la próxima semana';

  @override
  String weeklyAiErrorPrefix(String reason) {
    return 'No se pudo generar el análisis: $reason';
  }

  @override
  String get weeklyAiAdvisoryNote =>
      'Este análisis es orientativo a partir de tus métricas locales y no modifica tus rutinas ni sustituye la asesoría médica profesional.';

  @override
  String get homeWidgetTitle => 'Entreno de hoy';

  @override
  String get homeWidgetRestDay => 'Día de descanso';

  @override
  String get homeWidgetReadyStatus => 'Listo';

  @override
  String get homeWidgetDoneTodayStatus => 'Hecho hoy';

  @override
  String get homeWidgetGoalMetStatus => 'Meta lograda';

  @override
  String get homeWidgetTrainCta => 'Entrenar';
}
