import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/ai/gemini_coach_service.dart';
import '../../../core/ecosystem/cheflab_launcher_helper.dart';
import '../../../core/ecosystem/ecosystem_sync_service.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/preferences/training_preferences_repository.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/units/weight_unit_formatter.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/mesocycle_repository.dart';
import '../data/routine_repository.dart';
import '../data/workout_session_repository.dart';
import '../domain/active_workout_draft.dart';
import '../domain/exercise.dart';
import '../domain/exercise_adaptation_service.dart';
import '../domain/mesocycle.dart';
import '../domain/progression_engine_service.dart';
import '../domain/rest_timer_controller.dart';
import '../domain/rest_timer_notification_service.dart';
import '../domain/routine.dart';
import '../domain/workout_session.dart';
import 'widgets/ai_coach_sheet.dart';
import 'widgets/complementary_suggestions_card.dart';
import 'widgets/exercise_detail_sheet.dart';
import 'widgets/exercise_picker_sheet.dart';
import 'widgets/exercise_swap_sheet.dart';
import 'widgets/plate_calculator_modal.dart';
import 'widgets/rest_timer_banner.dart';

/// Pantalla de Sesión Activa (desde un día de rutina o en modo Entreno libre).
///
/// Incluye cronómetro de duración total, historial fantasma por ejercicio,
/// registro rápido de series, reemplazo en vivo, sugerencias complementarias,
/// acceso a técnica, Coach IA opcional y temporizador de descanso resiliente.
class ActiveWorkoutScreen extends StatefulWidget {
  const ActiveWorkoutScreen({
    super.key,
    this.routine,
    this.routineDay,
    this.initialDraft,
    this.sessionRepository,
    this.exerciseRepository,
    this.routineRepository,
    this.userProfileRepository,
    this.mesocycleRepository,
    this.coachService,
    this.ecosystemService,
    this.trainingPreferencesRepository,
    this.restNotificationService,
    this.adaptationService = const ExerciseAdaptationService(),
    this.progressionEngine = const ProgressionEngineService(),
    this.clock,
  });

  final Routine? routine;
  final RoutineDay? routineDay;
  final ActiveWorkoutDraft? initialDraft;
  final WorkoutSessionRepository? sessionRepository;
  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final UserProfileRepository? userProfileRepository;
  final MesocycleRepository? mesocycleRepository;
  final GeminiCoachService? coachService;
  final EcosystemSyncService? ecosystemService;
  final TrainingPreferencesRepository? trainingPreferencesRepository;
  final RestTimerNotificationService? restNotificationService;
  final ExerciseAdaptationService adaptationService;
  final ProgressionEngineService progressionEngine;
  final DateTime Function()? clock;

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen>
    with WidgetsBindingObserver {
  late final WorkoutSessionRepository _sessionRepository;
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;
  late final UserProfileRepository _userProfileRepository;
  late final MesocycleRepository _mesocycleRepository;
  late final GeminiCoachService _coachService;
  late final TrainingPreferencesRepository _trainingPreferencesRepository;
  late final RestTimerNotificationService _restNotificationService;
  late final DateTime Function() _clock;
  late final DateTime _startedAt;
  late final RestTimerController _restTimer;

  Timer? _durationTicker;
  Timer? _draftDebounce;
  int _elapsedSeconds = 0;
  bool _isLoadingHistory = true;
  bool _isSaving = false;
  bool _draftCleared = false;
  WeightUnit _weightUnit =
      TrainingPreferencesRepository.weightUnitNotifier.value;
  bool _keepScreenAwake = true;
  bool _restNotifEnabled = true;

  List<Exercise> _catalog = const <Exercise>[];
  UserBodyProfile _userProfile = const UserBodyProfile();
  Mesocycle? _activeMesocycle;
  final List<_ActiveExerciseEntry> _entries = <_ActiveExerciseEntry>[];
  final TextEditingController _notesController = TextEditingController();

  String _sessionTitle(BuildContext context) {
    final draft = widget.initialDraft;
    if (draft != null && draft.routineDayName.trim().isNotEmpty) {
      return draft.routineDayName;
    }
    final day = widget.routineDay;
    if (day != null) {
      return day.dayName;
    }
    return context.l10n.workoutFreeTitle;
  }

  String get _fallbackSessionTitle {
    final draft = widget.initialDraft;
    if (draft != null && draft.routineDayName.trim().isNotEmpty) {
      return draft.routineDayName;
    }
    final day = widget.routineDay;
    if (day != null && day.dayName.trim().isNotEmpty) {
      return day.dayName;
    }
    return 'Entreno libre';
  }

  int get _completedSetsCount => _entries.fold<int>(
    0,
    (sum, entry) => sum + entry.sets.where((s) => s.isCompleted).length,
  );

  double get _currentVolume => _entries.fold<double>(
    0,
    (sum, entry) =>
        sum +
        entry.sets
            .where((s) => s.isCompleted && s.setType.countsTowardAnalytics)
            .fold<double>(
              0,
              (s, row) => s + row.weightKgFor(_weightUnit) * row.reps,
            ),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _sessionRepository = widget.sessionRepository ?? WorkoutSessionRepository();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _mesocycleRepository = widget.mesocycleRepository ?? MesocycleRepository();
    _coachService = widget.coachService ?? GeminiCoachService();
    _trainingPreferencesRepository =
        widget.trainingPreferencesRepository ?? TrainingPreferencesRepository();
    _restNotificationService =
        widget.restNotificationService ?? RestTimerNotificationService();
    _clock = widget.clock ?? DateTime.now;
    _startedAt = widget.initialDraft?.startedAt ?? _clock();
    _elapsedSeconds = _clock().difference(_startedAt).inSeconds.clamp(0, 86400);

    _restTimer = RestTimerController(
      clock: _clock,
      onCompleted: _onRestCompleted,
      onScheduleChanged: _onRestScheduleChanged,
    );

    TrainingPreferencesRepository.weightUnitNotifier.addListener(
      _onWeightUnitChanged,
    );

    _notesController.addListener(_scheduleDraftSave);
    if (widget.initialDraft != null) {
      _initializeEntriesFromDraft(widget.initialDraft!);
    } else {
      _initializeEntriesFromRoutine();
    }
    _loadTrainingPreferences();
    _loadGhostHistory();
    _startDurationTicker();
    unawaited(_persistDraftNow());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TrainingPreferencesRepository.weightUnitNotifier.removeListener(
      _onWeightUnitChanged,
    );
    _durationTicker?.cancel();
    _draftDebounce?.cancel();
    _restTimer.dispose();
    unawaited(_restNotificationService.cancelRestNotification());
    unawaited(_setWakelock(false));
    _notesController.removeListener(_scheduleDraftSave);
    _notesController.dispose();
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _onWeightUnitChanged() {
    final next = TrainingPreferencesRepository.weightUnitNotifier.value;
    if (mounted && next != _weightUnit) {
      setState(() => _weightUnit = next);
    }
  }

  Future<void> _loadTrainingPreferences() async {
    final prefs = await _trainingPreferencesRepository.loadPreferences();
    if (!mounted) {
      return;
    }
    setState(() {
      _weightUnit = prefs.weightUnit;
      _keepScreenAwake = prefs.keepScreenAwake;
      _restNotifEnabled = prefs.restTimerNotificationsEnabled;
    });
    if (_keepScreenAwake) {
      await _setWakelock(true);
    }
  }

  Future<void> _setWakelock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (e, st) {
      logAppError('ActiveWorkoutScreen._setWakelock', e, st);
    }
  }

  void _onRestScheduleChanged(DateTime? endAt, String? exerciseName) {
    if (endAt == null) {
      unawaited(_restNotificationService.cancelRestNotification());
      return;
    }
    if (!_restNotifEnabled) {
      return;
    }
    final title = mounted ? context.l10n.restNotifTitle : 'Rest finished!';
    final body = mounted
        ? context.l10n.restNotifBody(exerciseName ?? _fallbackSessionTitle)
        : 'Time for your next set.';
    unawaited(
      _restNotificationService.scheduleRestFinished(
        endAt: endAt,
        title: title,
        body: body,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncElapsedDuration();
      _restTimer.syncWithClock();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_persistDraftNow());
    }
  }

  void _attachRowListeners(_EditableSetRow row) {
    row.weightController.addListener(_scheduleDraftSave);
    row.repsController.addListener(_scheduleDraftSave);
  }

  void _scheduleDraftSave() {
    if (_draftCleared || _isSaving) {
      return;
    }
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 250), () {
      unawaited(_persistDraftNow());
    });
  }

  ActiveWorkoutDraft _buildCurrentDraft() {
    final title = mounted ? _sessionTitle(context) : _fallbackSessionTitle;
    return ActiveWorkoutDraft(
      routineId: widget.routine?.id ?? widget.initialDraft?.routineId,
      routineDayIndex:
          widget.routineDay?.dayIndex ?? widget.initialDraft?.routineDayIndex,
      routineDayName: title,
      startedAt: _startedAt,
      updatedAt: _clock(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      entries: _entries
          .map(
            (entry) => DraftExerciseEntry(
              exerciseId: entry.exerciseId,
              displayName: entry.displayName,
              targetRepsLabel: entry.targetRepsLabel,
              targetRepMin: entry.targetRepMin,
              targetRepMax: entry.targetRepMax,
              weightIncrementKg: entry.weightIncrementKg,
              restSeconds: entry.restSeconds,
              supersetGroupId: entry.supersetGroupId,
              sets: entry.sets
                  .map(
                    (row) => DraftSetEntry(
                      setNumber: row.setNumber,
                      defaultReps: row.defaultReps,
                      weightText: row.weightController.text,
                      repsText: row.repsController.text,
                      setType: row.setType,
                      rir: row.rir,
                      isCompleted: row.isCompleted,
                      completedAt: row.completedAt,
                    ),
                  )
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
    );
  }

  Future<void> _persistDraftNow() async {
    if (_draftCleared || _isSaving) {
      return;
    }
    await _sessionRepository.saveActiveDraft(_buildCurrentDraft());
  }

  void _initializeEntriesFromDraft(ActiveWorkoutDraft draft) {
    _notesController.text = draft.notes ?? '';
    for (final item in draft.entries) {
      final sets = item.sets.map((s) {
        final row =
            _EditableSetRow(
                setNumber: s.setNumber,
                defaultReps: s.defaultReps,
                initialWeightText: s.weightText,
                initialRepsText: s.repsText,
              )
              ..setType = s.setType
              ..rir = s.rir
              ..isCompleted = s.isCompleted
              ..completedAt = s.completedAt;
        _attachRowListeners(row);
        return row;
      }).toList();
      final entry = _ActiveExerciseEntry(
        exerciseId: item.exerciseId,
        displayName: item.displayName,
        exercise: null,
        targetRepsLabel: item.targetRepsLabel,
        targetRepMin: item.targetRepMin,
        targetRepMax: item.targetRepMax,
        weightIncrementKg: item.weightIncrementKg,
        restSeconds: item.restSeconds,
        sets: sets,
      )..supersetGroupId = item.supersetGroupId;
      _entries.add(entry);
    }
  }

  void _startDurationTicker() {
    _durationTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _syncElapsedDuration(),
    );
  }

  void _syncElapsedDuration() {
    final nextElapsed = _clock().difference(_startedAt).inSeconds;
    if (nextElapsed != _elapsedSeconds && mounted) {
      setState(() {
        _elapsedSeconds = nextElapsed < 0 ? 0 : nextElapsed;
      });
    }
  }

  void _onRestCompleted() {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.activeWorkoutRestDoneMsg),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _initializeEntriesFromRoutine() {
    final day = widget.routineDay;
    if (day == null) {
      return;
    }
    for (final item in day.exercises) {
      final sets = List<_EditableSetRow>.generate(
        item.targetSets.clamp(1, 10),
        (index) {
          final row = _EditableSetRow(
            setNumber: index + 1,
            defaultReps: _parseTargetReps(item.targetReps),
          );
          _attachRowListeners(row);
          return row;
        },
      );
      _entries.add(
        _ActiveExerciseEntry(
          exerciseId: item.exerciseId,
          displayName: item.displayName,
          exercise: item.exercise,
          targetRepsLabel: item.targetReps,
          targetRepMin: item.effectiveRepMin,
          targetRepMax: item.effectiveRepMax,
          weightIncrementKg: item.effectiveWeightIncrementKg,
          restSeconds: item.restSeconds,
          sets: sets,
        ),
      );
    }
  }

  Future<void> _loadGhostHistory() async {
    final catalog = await _exerciseRepository.getExercises();
    final profile = await _userProfileRepository.getProfile();
    final activeMesocycle = await _mesocycleRepository.getActiveMesocycle();
    if (_entries.isEmpty) {
      if (mounted) {
        setState(() {
          _catalog = catalog;
          _userProfile = profile;
          _activeMesocycle = activeMesocycle;
          _isLoadingHistory = false;
        });
      }
      return;
    }

    final ids = _entries.map((e) => e.exerciseId);
    final recentMap = await _sessionRepository
        .getRecentCompletedSessionsForExercises(ids, limit: 3);
    if (!mounted) {
      return;
    }

    final isDeloadWeek = activeMesocycle?.isDeloadWeek ?? false;
    setState(() {
      _catalog = catalog;
      _userProfile = profile;
      _activeMesocycle = activeMesocycle;
      for (final entry in _entries) {
        entry.exercise ??= catalog
            .where((e) => e.id == entry.exerciseId)
            .firstOrNull;
        final recentSessions =
            recentMap[entry.exerciseId] ?? const <List<WorkoutSet>>[];
        final latestGhost = recentSessions.isNotEmpty
            ? recentSessions.first
            : const <WorkoutSet>[];
        entry.applyGhostHistory(latestGhost);
        entry.recommendation = widget.progressionEngine.evaluate(
          recentSessionsSets: recentSessions,
          targetRepMin: entry.targetRepMin,
          targetRepMax: entry.targetRepMax,
          weightIncrementKg: entry.weightIncrementKg,
          targetSets: entry.sets.length,
          exercise: entry.exercise,
          isMesocycleDeloadWeek: isDeloadWeek,
        );
      }
      _isLoadingHistory = false;
    });
  }

  int _parseTargetReps(String targetReps) {
    final match = RegExp(r'\d+').firstMatch(targetReps);
    if (match == null) {
      return 10;
    }
    return int.tryParse(match.group(0)!) ?? 10;
  }

  Future<void> _appendExerciseToSession(Exercise picked) async {
    final recentSessions = await _sessionRepository
        .getRecentCompletedSessionsForExercise(picked.id, limit: 3);
    if (!mounted) {
      return;
    }

    final ghostSets = recentSessions.isNotEmpty
        ? recentSessions.first
        : const <WorkoutSet>[];
    final setCount = ghostSets.isNotEmpty ? ghostSets.length.clamp(1, 6) : 3;
    final targetRepsLabel = picked.movementPattern == MovementPattern.core
        ? '12-15'
        : '8-12';
    final parsedRange = RoutineExercise.parseRepRange(targetRepsLabel);
    final increment = RoutineExercise.defaultWeightIncrementFor(picked);
    final entry =
        _ActiveExerciseEntry(
            exerciseId: picked.id,
            displayName: picked.name,
            exercise: picked,
            targetRepsLabel: targetRepsLabel,
            targetRepMin: parsedRange.$1,
            targetRepMax: parsedRange.$2,
            weightIncrementKg: increment,
            restSeconds: picked.fatigueLevel == FatigueLevel.high
                ? 120
                : picked.fatigueLevel == FatigueLevel.low
                ? 60
                : 90,
            sets: List<_EditableSetRow>.generate(setCount, (index) {
              final row = _EditableSetRow(
                setNumber: index + 1,
                defaultReps: 10,
              );
              _attachRowListeners(row);
              return row;
            }),
          )
          ..applyGhostHistory(ghostSets)
          ..recommendation = widget.progressionEngine.evaluate(
            recentSessionsSets: recentSessions,
            targetRepMin: parsedRange.$1,
            targetRepMax: parsedRange.$2,
            weightIncrementKg: increment,
            targetSets: setCount,
            exercise: picked,
            isMesocycleDeloadWeek: _activeMesocycle?.isDeloadWeek ?? false,
          );

    setState(() {
      _entries.add(entry);
    });
    unawaited(_persistDraftNow());
  }

  Future<void> _addExerciseOnTheFly() async {
    final excluded = _entries.map((e) => e.exerciseId).toSet();
    final picked = await ExercisePickerSheet.show(
      context,
      repository: _exerciseRepository,
      excludedExerciseIds: excluded,
    );
    if (picked == null || !mounted) {
      return;
    }
    await _appendExerciseToSession(picked);
  }

  Future<void> _swapExercise(int entryIndex) async {
    final currentEntry = _entries[entryIndex];
    final currentExercise =
        currentEntry.exercise ??
        _catalog.where((e) => e.id == currentEntry.exerciseId).firstOrNull;
    if (currentExercise == null) {
      return;
    }

    final canUpdateRoutine =
        widget.routine?.id != null && widget.routineDay != null;
    final excluded = _entries.map((e) => e.exerciseId).toSet();

    final result = await ExerciseSwapSheet.show(
      context,
      currentExercise: currentExercise,
      catalog: _catalog,
      excludeExerciseIds: excluded,
      canUpdateRoutine: canUpdateRoutine,
      jointSafeMode: _userProfile.shouldProtectJoints,
      recommendationStrategy: _userProfile.compositionAssessment.strategy,
      bodyProfile: _userProfile,
      coachService: _coachService,
    );
    if (result == null || !mounted) {
      return;
    }

    final replacement = result.replacement;
    final recentSessions = await _sessionRepository
        .getRecentCompletedSessionsForExercise(replacement.id, limit: 3);
    if (!mounted) {
      return;
    }

    final ghostSets = recentSessions.isNotEmpty
        ? recentSessions.first
        : const <WorkoutSet>[];

    if (result.updateRoutine && canUpdateRoutine) {
      await _routineRepository.replaceRoutineExercise(
        routineId: widget.routine!.id!,
        dayIndex: widget.routineDay!.dayIndex,
        oldExerciseId: currentEntry.exerciseId,
        newExercise: replacement,
      );
    }

    final increment = RoutineExercise.defaultWeightIncrementFor(replacement);
    final replacementEntry =
        _ActiveExerciseEntry(
            exerciseId: replacement.id,
            displayName: replacement.name,
            exercise: replacement,
            targetRepsLabel: currentEntry.targetRepsLabel,
            targetRepMin: currentEntry.targetRepMin,
            targetRepMax: currentEntry.targetRepMax,
            weightIncrementKg: increment,
            restSeconds: currentEntry.restSeconds,
            sets: List<_EditableSetRow>.generate(currentEntry.sets.length, (
              index,
            ) {
              final row = _EditableSetRow(
                setNumber: index + 1,
                defaultReps: _parseTargetReps(currentEntry.targetRepsLabel),
              );
              _attachRowListeners(row);
              return row;
            }),
          )
          ..applyGhostHistory(ghostSets)
          ..recommendation = widget.progressionEngine.evaluate(
            recentSessionsSets: recentSessions,
            targetRepMin: currentEntry.targetRepMin,
            targetRepMax: currentEntry.targetRepMax,
            weightIncrementKg: increment,
            targetSets: currentEntry.sets.length,
            exercise: replacement,
            isMesocycleDeloadWeek: _activeMesocycle?.isDeloadWeek ?? false,
          );

    if (!mounted) {
      return;
    }
    setState(() {
      _entries[entryIndex].dispose();
      _entries[entryIndex] = replacementEntry;
    });
    unawaited(_persistDraftNow());

    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.updateRoutine
                ? l10n.activeWorkoutSwappedRoutine(replacement.name)
                : l10n.activeWorkoutSwappedToday(replacement.name),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  List<Exercise> get _currentWorkedExercises {
    final list = <Exercise>[];
    for (final entry in _entries) {
      final resolved =
          entry.exercise ??
          _catalog.where((e) => e.id == entry.exerciseId).firstOrNull;
      if (resolved != null) {
        list.add(resolved);
      }
    }
    return list;
  }

  Future<void> _openAiCoach() {
    return AiCoachSheet.show(
      context,
      sessionTitle: _sessionTitle(context),
      currentExercises: _currentWorkedExercises,
      catalog: _catalog,
      coachService: _coachService,
    );
  }

  Future<void> _openPlateCalculator(_ActiveExerciseEntry entry) async {
    final activeRow =
        entry.sets.where((r) => !r.isCompleted).firstOrNull ??
        entry.sets.lastOrNull;
    final rowKg = activeRow?.weightKgFor(_weightUnit) ?? 0.0;
    final initialWeight = rowKg > 0 ? rowKg : 60.0;

    final selectedWeight = await PlateCalculatorModal.show(
      context,
      initialTargetWeightKg: initialWeight,
      weightUnit: _weightUnit,
    );
    if (selectedWeight == null || !mounted || activeRow == null) {
      return;
    }
    setState(() {
      activeRow.weightController.text = WeightUnitFormatter.formatNumber(
        selectedWeight,
        _weightUnit,
      );
    });
  }

  void _cycleSupersetGroup(_ActiveExerciseEntry entry) {
    const groups = <String?>[null, 'A', 'B', 'C'];
    final currentIdx = groups.indexOf(entry.supersetGroupId);
    final next = groups[(currentIdx + 1) % groups.length];
    setState(() {
      entry.supersetGroupId = next;
    });
    unawaited(_persistDraftNow());
  }

  void _applyProgressionRecommendation(_ActiveExerciseEntry entry) {
    final rec = entry.recommendation;
    if (rec == null) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      if (rec.recommendedSetsDelta < 0 && entry.sets.length > 1) {
        var toTrim = rec.recommendedSetsDelta.abs();
        for (
          var i = entry.sets.length - 1;
          i >= 0 && toTrim > 0 && entry.sets.length > 1;
          i--
        ) {
          if (!entry.sets[i].isCompleted &&
              entry.sets[i].setType != WorkoutSetType.warmup) {
            final removed = entry.sets.removeAt(i);
            removed.dispose();
            toTrim--;
          }
        }
        for (var i = 0; i < entry.sets.length; i++) {
          entry.sets[i].setNumber = i + 1;
        }
      }

      for (final row in entry.sets) {
        if (!row.isCompleted && row.setType != WorkoutSetType.warmup) {
          row.weightController.text = WeightUnitFormatter.formatNumber(
            rec.recommendedWeightKg,
            _weightUnit,
          );
          row.repsController.text = '${rec.recommendedReps}';
        }
      }
    });

    final l10n = context.l10n;
    final formattedWeight = WeightUnitFormatter.formatNumber(
      rec.recommendedWeightKg,
      _weightUnit,
    );
    final appliedMsg = l10n
        .progressionAppliedMsg(formattedWeight, rec.recommendedReps)
        .replaceAll(' kg', ' ${_weightUnit.label}');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(appliedMsg),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _pickSetType(_EditableSetRow row) async {
    final l10n = context.l10n;
    var selectedType = row.setType;
    var selectedRir = row.rir;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final theme = Theme.of(sheetContext);
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.setTypePickerTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (final type in WorkoutSetType.values)
                      ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selected: selectedType == type,
                        leading: CircleAvatar(
                          radius: 14,
                          child: Text(
                            type.shortCode.isEmpty
                                ? '${row.setNumber}'
                                : type.shortCode,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(type.localizedLabel(l10n)),
                        subtitle: type == WorkoutSetType.warmup
                            ? Text(
                                l10n.setTypeWarmupNote,
                                style: theme.textTheme.labelSmall,
                              )
                            : null,
                        trailing: selectedType == type
                            ? const Icon(Icons.check_rounded, size: 18)
                            : null,
                        onTap: () {
                          selectedType = type;
                          setState(() => row.setType = type);
                          unawaited(_persistDraftNow());
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    const Divider(height: 20),
                    Text(
                      l10n.setRirSectionTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: Text(l10n.setRirNone),
                          selected: selectedRir == null,
                          onSelected: (_) {
                            setSheetState(() => selectedRir = null);
                            setState(() => row.rir = null);
                            unawaited(_persistDraftNow());
                          },
                        ),
                        for (var rir = 0; rir <= 5; rir++)
                          ChoiceChip(
                            label: Text(l10n.setRirOption(rir, 10 - rir)),
                            selected: selectedRir == rir,
                            onSelected: (_) {
                              setSheetState(() => selectedRir = rir);
                              setState(() => row.rir = rir);
                              unawaited(_persistDraftNow());
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _fillFromGhost(_EditableSetRow row) {
    final ghost = row.ghostSet;
    if (ghost == null) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      row.weightController.text = WeightUnitFormatter.formatNumber(
        ghost.weightKg,
        _weightUnit,
      );
      row.repsController.text = '${ghost.reps}';
    });
  }

  void _addSet(_ActiveExerciseEntry entry) {
    setState(() {
      final previous = entry.sets.isNotEmpty ? entry.sets.last : null;
      final newRow = _EditableSetRow(
        setNumber: entry.sets.length + 1,
        defaultReps: previous?.reps ?? _parseTargetReps(entry.targetRepsLabel),
        initialWeightText: previous?.weightController.text ?? '',
        initialRepsText: previous?.repsController.text ?? '',
        ghostSet: entry.ghostForSetNumber(entry.sets.length + 1),
      );
      _attachRowListeners(newRow);
      entry.sets.add(newRow);
    });
    unawaited(_persistDraftNow());
  }

  void _removeSet(_ActiveExerciseEntry entry, int setIndex) {
    if (entry.sets.length <= 1) {
      return;
    }
    setState(() {
      final removed = entry.sets.removeAt(setIndex);
      removed.dispose();
      for (var i = 0; i < entry.sets.length; i++) {
        entry.sets[i].setNumber = i + 1;
      }
    });
    unawaited(_persistDraftNow());
  }

  void _toggleSetCompleted(_ActiveExerciseEntry entry, _EditableSetRow row) {
    setState(() {
      if (!row.isCompleted) {
        // Autocompleta con valores fantasma o por defecto si el campo está vacío.
        if (row.weightController.text.trim().isEmpty) {
          final fallbackWeight = row.ghostSet?.weightKg ?? 0;
          row.weightController.text = WeightUnitFormatter.formatNumber(
            fallbackWeight,
            _weightUnit,
          );
        }
        if (row.repsController.text.trim().isEmpty) {
          final fallbackReps = row.ghostSet?.reps ?? row.defaultReps;
          row.repsController.text = '$fallbackReps';
        }
        row.isCompleted = true;
        row.completedAt = _clock();
        HapticFeedback.selectionClick();
        _restTimer.start(
          seconds: entry.restSeconds,
          exerciseName: entry.displayName,
        );
      } else {
        row.isCompleted = false;
        row.completedAt = null;
      }
    });
    unawaited(_persistDraftNow());
  }

  Future<void> _confirmExitIfNeeded() async {
    if (_completedSetsCount == 0) {
      _draftCleared = true;
      _draftDebounce?.cancel();
      await _sessionRepository.clearActiveDraft();
      if (mounted) {
        Navigator.of(context).pop(false);
      }
      return;
    }
    final l10n = context.l10n;
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.activeWorkoutExitTitle),
          content: Text(l10n.activeWorkoutExitBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.activeWorkoutKeepTraining),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.activeWorkoutDiscard),
            ),
          ],
        );
      },
    );
    if (shouldDiscard == true && mounted) {
      _draftCleared = true;
      _draftDebounce?.cancel();
      await _sessionRepository.clearActiveDraft();
      if (mounted) {
        Navigator.of(context).pop(false);
      }
    }
  }

  Future<void> _finishWorkout() async {
    if (_isSaving) {
      return;
    }

    final completedSets = <WorkoutSet>[];
    for (final entry in _entries) {
      var setNumber = 1;
      for (final row in entry.sets) {
        if (!row.isCompleted) {
          continue;
        }
        completedSets.add(
          WorkoutSet(
            exerciseId: entry.exerciseId,
            setNumber: setNumber++,
            weightKg: row.weightKgFor(_weightUnit),
            reps: row.reps,
            isCompleted: true,
            completedAt: row.completedAt ?? _clock(),
            setType: row.setType,
            supersetGroupId: entry.supersetGroupId,
            rir: row.rir,
            rpe: row.rir != null ? (10 - row.rir!).toDouble() : null,
          ),
        );
      }
    }

    if (completedSets.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.activeWorkoutNoSetsWarning),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final sessionTitle = _sessionTitle(context);
    setState(() => _isSaving = true);
    _restTimer.skip();
    _durationTicker?.cancel();
    unawaited(_restNotificationService.cancelRestNotification());
    unawaited(_setWakelock(false));

    final endedAt = _clock();
    final durationSeconds = endedAt
        .difference(_startedAt)
        .inSeconds
        .clamp(1, 86400);
    final totalVolume = completedSets.fold<double>(
      0,
      (sum, item) => sum + item.volume,
    );
    final estimatedCalories = WorkoutSession.estimateStrengthCalories(
      durationSeconds: durationSeconds,
      completedSets: completedSets.length,
      bodyWeightKg: _userProfile.effectiveBodyWeightKg,
    );

    final session = WorkoutSession(
      routineId: widget.routine?.id ?? widget.initialDraft?.routineId,
      routineDayName: sessionTitle,
      startedAt: _startedAt,
      endedAt: endedAt,
      durationSeconds: durationSeconds,
      totalVolume: totalVolume,
      estimatedCalories: estimatedCalories,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      sets: completedSets,
    );

    await _sessionRepository.saveSession(session, completedSets);
    _draftCleared = true;
    _draftDebounce?.cancel();
    await _sessionRepository.clearActiveDraft();
    if (!mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _WorkoutSummaryDialog(
          title: sessionTitle,
          durationFormatted: _formatDuration(durationSeconds),
          totalVolume: totalVolume,
          weightUnit: _weightUnit,
          completedSets: completedSets.length,
          estimatedCalories: estimatedCalories,
          onOpenChefLab: () async {
            await launchChefLabWithFeedback(
              context,
              service: widget.ecosystemService ?? EcosystemSyncService(),
              caloriesBurned: estimatedCalories,
              workoutType: 'fuerza',
            );
          },
        );
      },
    );

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  static String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;
    final seconds = safe % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExitIfNeeded();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.activeWorkoutCloseTooltip,
            onPressed: _confirmExitIfNeeded,
            icon: const Icon(Icons.close_rounded),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _sessionTitle(context),
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.timer_outlined,
                    size: 13,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDuration(_elapsedSeconds),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${l10n.commonSetsCount(_completedSetsCount)} · '
                    '${WeightUnitFormatter.formatWithUnit(_currentVolume, _weightUnit)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: <Widget>[
            IconButton(
              tooltip: l10n.activeWorkoutAskCoachTooltip,
              onPressed: _openAiCoach,
              icon: const Icon(Icons.auto_awesome_outlined),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: _isSaving ? null : _finishWorkout,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Text(l10n.activeWorkoutFinishBtn),
              ),
            ),
          ],
        ),
        body: _isLoadingHistory
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: <Widget>[
                  if (_activeMesocycle?.isDeloadWeek ?? false) ...<Widget>[
                    SectionCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: theme
                          .extension<FormLabColors>()!
                          .readinessYellow
                          .withValues(alpha: 0.55),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.spa_outlined,
                            color: theme
                                .extension<FormLabColors>()!
                                .readinessYellow,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.mesocycleDeloadBanner(
                                _activeMesocycle!.currentWeek,
                                _activeMesocycle!.totalWeeks,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_entries.isEmpty)
                    SectionCard(
                      child: Column(
                        children: <Widget>[
                          Icon(
                            Icons.fitness_center_rounded,
                            size: 36,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.activeWorkoutFreeEmptyTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.activeWorkoutFreeEmptyDesc,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < _entries.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 14),
                      _ActiveExerciseCard(
                        entry: _entries[i],
                        weightUnit: _weightUnit,
                        onAddSet: () => _addSet(_entries[i]),
                        onRemoveSet: (setIdx) =>
                            _removeSet(_entries[i], setIdx),
                        onToggleSet: (row) =>
                            _toggleSetCompleted(_entries[i], row),
                        onPickSetType: _pickSetType,
                        onFillFromGhost: _fillFromGhost,
                        onApplyRecommendation: () =>
                            _applyProgressionRecommendation(_entries[i]),
                        onToggleSuperset: () =>
                            _cycleSupersetGroup(_entries[i]),
                        onOpenPlateCalculator:
                            _entries[i].exercise?.equipment ==
                                EquipmentType.barbell
                            ? () => _openPlateCalculator(_entries[i])
                            : null,
                        onSwap: () => _swapExercise(i),
                        onOpenTechnique: _entries[i].exercise != null
                            ? () => ExerciseDetailSheet.show(
                                context,
                                _entries[i].exercise!,
                              )
                            : null,
                      ),
                    ],
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _addExerciseOnTheFly,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.activeWorkoutAddExerciseBtn),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: _openAiCoach,
                        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                        label: Text(l10n.activeWorkoutCoachBtn),
                      ),
                    ],
                  ),
                  if (_entries.isNotEmpty && _catalog.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    ComplementarySuggestionsCard(
                      title: l10n.activeWorkoutComplementaryTitle,
                      suggestions: widget.adaptationService
                          .suggestComplementaryExercises(
                            workedExercises: _currentWorkedExercises,
                            catalog: _catalog,
                          ),
                      onAdd: (exercise) async {
                        await _appendExerciseToSession(exercise);
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                l10n.activeWorkoutExerciseAdded(exercise.name),
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: l10n.activeWorkoutNotesLabel,
                      hintText: l10n.activeWorkoutNotesHint,
                      filled: true,
                      fillColor: colorScheme.surfaceContainer,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: RestTimerBanner(controller: _restTimer),
      ),
    );
  }
}

class _ActiveExerciseCard extends StatelessWidget {
  const _ActiveExerciseCard({
    required this.entry,
    required this.weightUnit,
    required this.onAddSet,
    required this.onRemoveSet,
    required this.onToggleSet,
    required this.onPickSetType,
    required this.onFillFromGhost,
    required this.onApplyRecommendation,
    required this.onToggleSuperset,
    required this.onSwap,
    this.onOpenPlateCalculator,
    this.onOpenTechnique,
  });

  final _ActiveExerciseEntry entry;
  final WeightUnit weightUnit;
  final VoidCallback onAddSet;
  final ValueChanged<int> onRemoveSet;
  final ValueChanged<_EditableSetRow> onToggleSet;
  final ValueChanged<_EditableSetRow> onPickSetType;
  final ValueChanged<_EditableSetRow> onFillFromGhost;
  final VoidCallback onApplyRecommendation;
  final VoidCallback onToggleSuperset;
  final VoidCallback onSwap;
  final VoidCallback? onOpenPlateCalculator;
  final VoidCallback? onOpenTechnique;

  String _recommendationLabel(
    BuildContext context,
    ProgressionRecommendation rec,
  ) {
    final l10n = context.l10n;
    final weight = WeightUnitFormatter.formatNumber(
      rec.recommendedWeightKg,
      weightUnit,
    );
    final raw = switch (rec.action) {
      ProgressionAction.increaseWeight => l10n.progressionIncreaseWeightChip(
        weight,
        rec.recommendedReps,
      ),
      ProgressionAction.increaseReps => l10n.progressionIncreaseRepsChip(
        weight,
      ),
      ProgressionAction.miniDeload => l10n.progressionMiniDeloadChip(
        weight,
        rec.recommendedReps,
      ),
      ProgressionAction.mesocycleDeload => l10n.progressionMesocycleDeloadChip(
        weight,
        rec.recommendedReps,
        rec.recommendedSetsDelta,
      ),
    };
    return weightUnit == WeightUnit.kg
        ? raw
        : raw.replaceAll(' kg', ' ${weightUnit.label}');
  }

  Color _recommendationColor(
    ProgressionAction action,
    ColorScheme colorScheme,
    FormLabColors colors,
  ) {
    return switch (action) {
      ProgressionAction.increaseWeight => colors.readinessGreen,
      ProgressionAction.increaseReps => colorScheme.secondary,
      ProgressionAction.miniDeload => colors.readinessYellow,
      ProgressionAction.mesocycleDeload => colors.mobilityAccent,
    };
  }

  IconData _recommendationIcon(ProgressionAction action) {
    return switch (action) {
      ProgressionAction.increaseWeight => Icons.trending_up_rounded,
      ProgressionAction.increaseReps => Icons.add_circle_outline_rounded,
      ProgressionAction.miniDeload => Icons.warning_amber_rounded,
      ProgressionAction.mesocycleDeload => Icons.spa_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      borderColor: entry.supersetGroupId != null
          ? colors.mobilityAccent.withValues(alpha: 0.65)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.exercise?.localizedName(
                            Localizations.localeOf(context).languageCode,
                          ) ??
                          entry.displayName,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          l10n.activeWorkoutTargetMeta(
                            entry.targetRepsLabel,
                            entry.restSeconds,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (entry.supersetGroupId != null)
                          StatusPill(
                            label: l10n.supersetBadge(entry.supersetGroupId!),
                            color: colors.mobilityAccent,
                            icon: Icons.link_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onOpenPlateCalculator != null)
                IconButton(
                  tooltip: l10n.activeWorkoutPlateCalcTooltip,
                  onPressed: onOpenPlateCalculator,
                  icon: Icon(
                    Icons.calculate_outlined,
                    color: colorScheme.secondary,
                  ),
                ),
              TextButton.icon(
                onPressed: onSwap,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 34),
                ),
                icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                label: Text(l10n.activeWorkoutSwapBtn),
              ),
              if (onOpenTechnique != null)
                IconButton(
                  tooltip: l10n.activeWorkoutTechniqueTooltip,
                  onPressed: onOpenTechnique,
                  icon: Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.primary,
                  ),
                ),
            ],
          ),
          if (entry.recommendation != null) ...<Widget>[
            const SizedBox(height: 8),
            Tooltip(
              message: l10n.progressionApplyTooltip,
              child: InkWell(
                onTap: onApplyRecommendation,
                borderRadius: BorderRadius.circular(999),
                child: StatusPill(
                  label: _recommendationLabel(context, entry.recommendation!),
                  color: _recommendationColor(
                    entry.recommendation!.action,
                    colorScheme,
                    colors,
                  ),
                  icon: _recommendationIcon(entry.recommendation!.action),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              SizedBox(
                width: 34,
                child: Text(
                  '#',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  l10n.activeWorkoutColHistory,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  weightUnit == WeightUnit.kg
                      ? l10n.activeWorkoutColWeight
                      : weightUnit.label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 2,
                child: Text(
                  l10n.activeWorkoutColReps,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < entry.sets.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _SetInputRow(
              row: entry.sets[i],
              weightUnit: weightUnit,
              completedColor: colors.readinessGreen,
              canDelete: entry.sets.length > 1,
              onToggleComplete: () => onToggleSet(entry.sets[i]),
              onPickSetType: () => onPickSetType(entry.sets[i]),
              onFillFromGhost: () => onFillFromGhost(entry.sets[i]),
              onDelete: () => onRemoveSet(i),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              TextButton.icon(
                onPressed: onAddSet,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: Text(l10n.activeWorkoutAddSetBtn),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onToggleSuperset,
                icon: Icon(
                  Icons.link_rounded,
                  size: 16,
                  color: entry.supersetGroupId != null
                      ? colors.mobilityAccent
                      : colorScheme.onSurfaceVariant,
                ),
                label: Text(
                  entry.supersetGroupId != null
                      ? l10n.supersetBadge(entry.supersetGroupId!)
                      : l10n.supersetLinkTooltip,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: entry.supersetGroupId != null
                        ? colors.mobilityAccent
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetInputRow extends StatelessWidget {
  const _SetInputRow({
    required this.row,
    required this.weightUnit,
    required this.completedColor,
    required this.canDelete,
    required this.onToggleComplete,
    required this.onPickSetType,
    required this.onFillFromGhost,
    required this.onDelete,
  });

  final _EditableSetRow row;
  final WeightUnit weightUnit;
  final Color completedColor;
  final bool canDelete;
  final VoidCallback onToggleComplete;
  final VoidCallback onPickSetType;
  final VoidCallback onFillFromGhost;
  final VoidCallback onDelete;

  String _formatGhostCompact(BuildContext context, WorkoutSet? ghost) {
    if (ghost == null) {
      return '--';
    }
    final weight = WeightUnitFormatter.formatNumber(ghost.weightKg, weightUnit);
    final raw = context.l10n.activeWorkoutGhostPrefix(weight, ghost.reps);
    return weightUnit == WeightUnit.kg
        ? raw
        : raw.replaceAll(' kg', ' ${weightUnit.label}');
  }

  Color _setTypeColor(
    WorkoutSetType type,
    ColorScheme colorScheme,
    FormLabColors colors,
  ) {
    return switch (type) {
      WorkoutSetType.normal => colorScheme.onSurface,
      WorkoutSetType.warmup => colors.readinessYellow,
      WorkoutSetType.dropset => colors.mobilityAccent,
      WorkoutSetType.failure => colors.readinessRed,
      WorkoutSetType.myorep => colorScheme.secondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final badgeColor = _setTypeColor(row.setType, colorScheme, colors);
    final hasGhost = row.ghostSet != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: row.isCompleted
            ? completedColor.withValues(alpha: 0.1)
            : colorScheme.surfaceContainerHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: row.isCompleted
              ? completedColor.withValues(alpha: 0.45)
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: <Widget>[
          Tooltip(
            message: row.setType == WorkoutSetType.warmup
                ? '${row.setType.localizedLabel(l10n)} · ${l10n.setTypeWarmupNote}'
                : row.setType.localizedLabel(l10n),
            child: InkWell(
              onTap: onPickSetType,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: row.setType == WorkoutSetType.normal
                      ? colorScheme.surfaceContainer
                      : badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: row.setType == WorkoutSetType.normal
                        ? colorScheme.outlineVariant
                        : badgeColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      row.setType.shortCode.isEmpty
                          ? '${row.setNumber}'
                          : row.setType.shortCode,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    if (row.rir != null)
                      Text(
                        'R${row.rir}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          height: 1.0,
                          color: colorScheme.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: hasGhost
                ? Tooltip(
                    message: l10n.activeWorkoutTapToFillTooltip,
                    child: InkWell(
                      onTap: onFillFromGhost,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          _formatGhostCompact(context, row.ghostSet),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  )
                : Text(
                    '--',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
          Expanded(
            flex: 2,
            child: TextField(
              controller: row.weightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: row.ghostSet != null
                    ? WeightUnitFormatter.formatNumber(
                        row.ghostSet!.weightKg,
                        weightUnit,
                      )
                    : '0',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 8,
                ),
                filled: true,
                fillColor: colorScheme.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: TextField(
              controller: row.repsController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: '${row.ghostSet?.reps ?? row.defaultReps}',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 8,
                ),
                filled: true,
                fillColor: colorScheme.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: row.isCompleted
                ? l10n.activeWorkoutUncheckSetTooltip
                : l10n.activeWorkoutCompleteSetTooltip,
            onPressed: onToggleComplete,
            style: IconButton.styleFrom(
              backgroundColor: row.isCompleted
                  ? completedColor
                  : colorScheme.surfaceContainer,
              foregroundColor: row.isCompleted
                  ? Colors.white
                  : colorScheme.onSurfaceVariant,
              minimumSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.check_rounded, size: 19),
          ),
          if (canDelete)
            InkWell(
              onTap: onDelete,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.remove_circle_outline_rounded,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkoutSummaryDialog extends StatelessWidget {
  const _WorkoutSummaryDialog({
    required this.title,
    required this.durationFormatted,
    required this.totalVolume,
    required this.weightUnit,
    required this.completedSets,
    required this.estimatedCalories,
    required this.onOpenChefLab,
  });

  final String title;
  final String durationFormatted;
  final double totalVolume;
  final WeightUnit weightUnit;
  final int completedSets;
  final int estimatedCalories;
  final VoidCallback onOpenChefLab;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return AlertDialog(
      title: Row(
        children: <Widget>[
          Icon(Icons.emoji_events_outlined, color: colors.readinessGreen),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.activeWorkoutSummaryTitle)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryMetric(
                  label: l10n.activeWorkoutSummaryDuration,
                  value: durationFormatted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryMetric(
                  label: l10n.activeWorkoutSummarySets,
                  value: '$completedSets',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryMetric(
                  label: l10n.activeWorkoutSummaryVolume,
                  value: WeightUnitFormatter.formatWithUnit(
                    totalVolume,
                    weightUnit,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryMetric(
                  label: l10n.activeWorkoutSummaryCalories,
                  value: '$estimatedCalories kcal',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpenChefLab,
              icon: const Icon(Icons.restaurant_menu_outlined, size: 18),
              label: Text(l10n.settingsChefLabBtn),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonContinue),
          ),
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveExerciseEntry {
  _ActiveExerciseEntry({
    required this.exerciseId,
    required this.displayName,
    required this.exercise,
    required this.targetRepsLabel,
    required this.targetRepMin,
    required this.targetRepMax,
    required this.weightIncrementKg,
    required this.restSeconds,
    required this.sets,
  });

  final String exerciseId;
  final String displayName;
  Exercise? exercise;
  final String targetRepsLabel;
  final int targetRepMin;
  final int targetRepMax;
  final double weightIncrementKg;
  final int restSeconds;
  final List<_EditableSetRow> sets;
  String? supersetGroupId;
  ProgressionRecommendation? recommendation;
  List<WorkoutSet> _ghostSets = const <WorkoutSet>[];

  void applyGhostHistory(List<WorkoutSet> ghostSets) {
    _ghostSets = ghostSets;
    for (var i = 0; i < sets.length; i++) {
      sets[i].ghostSet = ghostForSetNumber(i + 1);
    }
  }

  WorkoutSet? ghostForSetNumber(int setNumber) {
    if (_ghostSets.isEmpty) {
      return null;
    }
    for (final ghost in _ghostSets) {
      if (ghost.setNumber == setNumber) {
        return ghost;
      }
    }
    return _ghostSets.last;
  }

  void dispose() {
    for (final set in sets) {
      set.dispose();
    }
  }
}

class _EditableSetRow {
  _EditableSetRow({
    required this.setNumber,
    required this.defaultReps,
    String initialWeightText = '',
    String initialRepsText = '',
    this.ghostSet,
  }) : weightController = TextEditingController(text: initialWeightText),
       repsController = TextEditingController(text: initialRepsText);

  int setNumber;
  final int defaultReps;
  final TextEditingController weightController;
  final TextEditingController repsController;
  WorkoutSet? ghostSet;
  WorkoutSetType setType = WorkoutSetType.normal;
  int? rir;
  bool isCompleted = false;
  DateTime? completedAt;

  double weightKgFor(WeightUnit unit) {
    final normalized = weightController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      return ghostSet?.weightKg ?? 0;
    }
    return WeightUnitFormatter.displayToKg(parsed, unit);
  }

  int get reps {
    return int.tryParse(repsController.text.trim()) ??
        (ghostSet?.reps ?? defaultReps);
  }

  void dispose() {
    weightController.dispose();
    repsController.dispose();
  }
}
