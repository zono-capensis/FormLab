import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/preferences/training_preferences_repository.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/units/weight_unit_formatter.dart';
import '../../../core/widgets/section_card.dart';
import '../data/cardio_repository.dart';
import '../data/exercise_repository.dart';
import '../data/routine_repository.dart';
import '../domain/exercise.dart';
import '../domain/photo_routine_scanner_service.dart';
import 'cardio_page.dart';
import 'widgets/exercise_detail_sheet.dart';
import 'widgets/exercise_picker_sheet.dart';

typedef ImagePathPicker = Future<String?> Function(ImageSource source);

/// Flujo en 3 pasos para escanear fotos de carteles/máquinas o pegar texto,
/// revisar ejercicios/cardio detectados y guardar la rutina lista para entrenar.
class PhotoScannerScreen extends StatefulWidget {
  const PhotoScannerScreen({
    super.key,
    this.exerciseRepository,
    this.routineRepository,
    this.cardioRepository,
    this.userProfileRepository,
    this.scannerService,
    this.imagePathPicker,
  });

  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final CardioRepository? cardioRepository;
  final UserProfileRepository? userProfileRepository;
  final PhotoRoutineScannerService? scannerService;
  final ImagePathPicker? imagePathPicker;

  @override
  State<PhotoScannerScreen> createState() => _PhotoScannerScreenState();
}

class _PhotoScannerScreenState extends State<PhotoScannerScreen> {
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;
  late final CardioRepository _cardioRepository;
  late final UserProfileRepository _userProfileRepository;
  late final PhotoRoutineScannerService _scannerService;
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _manualTextController = TextEditingController();
  final TextEditingController _routineNameController = TextEditingController();

  List<Exercise> _catalog = const <Exercise>[];
  UserBodyProfile _userProfile = const UserBodyProfile();
  WeightUnit _weightUnit =
      TrainingPreferencesRepository.weightUnitNotifier.value;
  bool _isProcessing = false;
  bool _isSaving = false;
  bool _showManualPaste = false;
  String? _errorMessage;

  PhotoScanResult? _scanResult;
  final List<_ReviewableScannedItem> _reviewItems = <_ReviewableScannedItem>[];

  @override
  void initState() {
    super.initState();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _cardioRepository = widget.cardioRepository ?? CardioRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _scannerService = widget.scannerService ?? PhotoRoutineScannerService();
    TrainingPreferencesRepository.weightUnitNotifier.addListener(
      _onWeightUnitChanged,
    );
    _loadContext();
  }

  @override
  void dispose() {
    TrainingPreferencesRepository.weightUnitNotifier.removeListener(
      _onWeightUnitChanged,
    );
    _manualTextController.dispose();
    _routineNameController.dispose();
    for (final item in _reviewItems) {
      item.dispose();
    }
    super.dispose();
  }

  void _onWeightUnitChanged() {
    final nextUnit = TrainingPreferencesRepository.weightUnitNotifier.value;
    if (nextUnit == _weightUnit) {
      return;
    }
    final previousUnit = _weightUnit;
    for (final item in _reviewItems) {
      final parsedDisplay = double.tryParse(
        item.weightController.text.trim().replaceAll(',', '.'),
      );
      if (parsedDisplay != null) {
        final kg = WeightUnitFormatter.displayToKg(parsedDisplay, previousUnit);
        item.weightController.text = WeightUnitFormatter.formatNumber(
          kg,
          nextUnit,
        );
      }
    }
    if (mounted) {
      setState(() => _weightUnit = nextUnit);
    }
  }

  Future<void> _loadContext() async {
    final catalog = await _exerciseRepository.getExercises();
    final profile = await _userProfileRepository.getProfile();
    if (!mounted) {
      return;
    }
    setState(() {
      _catalog = catalog;
      _userProfile = profile;
    });
  }

  Future<void> _pickAndScan(ImageSource source) async {
    final l10n = context.l10n;
    if (_catalog.isEmpty) {
      await _loadContext();
    }
    if (!mounted) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final String? imagePath;
      if (widget.imagePathPicker != null) {
        imagePath = await widget.imagePathPicker!(source);
      } else {
        final picked = await _imagePicker.pickImage(
          source: source,
          imageQuality: 90,
        );
        imagePath = picked?.path;
      }

      if (!mounted) {
        return;
      }
      if (imagePath == null || imagePath.isEmpty) {
        setState(() => _isProcessing = false);
        return;
      }

      final result = await _scannerService.scanImageFile(
        imagePath: imagePath,
        catalog: _catalog,
        jointSafeMode: _userProfile.shouldProtectJoints,
      );
      if (!mounted) {
        return;
      }
      _applyScanResult(result, l10n);
    } on PlatformException catch (e, st) {
      logAppError('PhotoScannerScreen.pickImage.PlatformException', e, st);
      if (!mounted) {
        return;
      }
      setState(() {
        _isProcessing = false;
        _showManualPaste = true;
        _errorMessage = l10n.scannerPermissionError;
      });
    } catch (e, st) {
      logAppError('PhotoScannerScreen.pickImage', e, st);
      if (!mounted) {
        return;
      }
      setState(() {
        _isProcessing = false;
        _showManualPaste = true;
        _errorMessage = l10n.scannerPermissionError;
      });
    }
  }

  Future<void> _analyzeManualText() async {
    final l10n = context.l10n;
    if (_catalog.isEmpty) {
      await _loadContext();
    }
    if (!mounted) {
      return;
    }
    final raw = _manualTextController.text.trim();
    if (raw.isEmpty) {
      setState(() => _errorMessage = l10n.scannerNoTextError);
      return;
    }

    final result = _scannerService.matchTextToRoutine(
      rawText: raw,
      catalog: _catalog,
      jointSafeMode: _userProfile.shouldProtectJoints,
    );
    _applyScanResult(result, l10n);
  }

  void _applyScanResult(PhotoScanResult result, dynamic l10n) {
    if (result.rawText.trim().isEmpty) {
      setState(() {
        _isProcessing = false;
        _showManualPaste = true;
        _errorMessage = context.l10n.scannerNoTextError;
      });
      return;
    }
    if (!result.hasAnyDetection) {
      setState(() {
        _isProcessing = false;
        _showManualPaste = true;
        _manualTextController.text = result.rawText;
        _errorMessage = context.l10n.scannerNoMatchesError;
      });
      return;
    }

    for (final old in _reviewItems) {
      old.dispose();
    }
    _reviewItems
      ..clear()
      ..addAll(
        result.exerciseMatches.map(
          (match) =>
              _ReviewableScannedItem.fromMatch(match, weightUnit: _weightUnit),
        ),
      );

    final envLabel = result.detectedEnvironment.localizedLabel(context.l10n);
    _routineNameController.text = context.l10n.scannerDefaultRoutineName(
      envLabel,
    );

    setState(() {
      _isProcessing = false;
      _errorMessage = null;
      _scanResult = result;
    });
  }

  Future<void> _swapMappedExercise(int index) async {
    final picked = await ExercisePickerSheet.show(
      context,
      repository: _exerciseRepository,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _reviewItems[index].exercise = picked;
    });
  }

  Future<void> _createRoutine() async {
    final result = _scanResult;
    if (result == null || _isSaving) {
      return;
    }
    final selected = _reviewItems
        .where((item) => item.included)
        .map((item) => item.toMatch(weightUnit: _weightUnit))
        .toList(growable: false);
    if (selected.isEmpty) {
      return;
    }

    setState(() => _isSaving = true);
    final routine = _scannerService.buildRoutineFromSelection(
      name: _routineNameController.text.trim(),
      environment: result.detectedEnvironment,
      selectedItems: selected,
    );
    await _routineRepository.saveRoutine(routine);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.scannerRoutineCreatedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
    Navigator.of(context).pop(true);
  }

  void _resetToStep1() {
    setState(() {
      _scanResult = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isReviewStep = _scanResult != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scannerTitle),
        actions: <Widget>[
          if (isReviewStep)
            TextButton(
              onPressed: _resetToStep1,
              child: Text(l10n.scannerRetryBtn),
            ),
        ],
      ),
      body: _isProcessing
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(l10n.scannerProcessing),
                ],
              ),
            )
          : isReviewStep
          ? _buildReviewStep(context)
          : _buildCaptureStep(context),
    );
  }

  Widget _buildCaptureStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        StatusPill(
          label: l10n.scannerStep1Badge,
          color: colorScheme.primary,
          icon: Icons.document_scanner_outlined,
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.scannerIntroTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l10n.scannerIntroDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _pickAndScan(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(l10n.scannerCameraBtn),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickAndScan(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(l10n.scannerGalleryBtn),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() => _showManualPaste = !_showManualPaste);
                  },
                  icon: const Icon(Icons.paste_rounded, size: 18),
                  label: Text(l10n.scannerPasteBtn),
                ),
              ),
            ],
          ),
        ),
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 12),
          SectionCard(
            padding: const EdgeInsets.all(12),
            borderColor: colors.readinessYellow.withValues(alpha: 0.55),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  color: colors.readinessYellow,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_showManualPaste) ...<Widget>[
          const SizedBox(height: 14),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: _manualTextController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: l10n.scannerPasteHint,
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHigh,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _analyzeManualText,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(l10n.scannerAnalyzeTextBtn),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final result = _scanResult!;
    final selectedCount = _reviewItems.where((i) => i.included).length;
    final langCode = Localizations.localeOf(context).languageCode;

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  StatusPill(
                    label: l10n.scannerStep2Badge,
                    color: colorScheme.primary,
                    icon: Icons.fact_check_outlined,
                  ),
                  StatusPill(
                    label: l10n.scannerDetectedEnv(
                      result.detectedEnvironment.localizedLabel(l10n),
                    ),
                    color: colorScheme.secondary,
                  ),
                  if (_userProfile.shouldProtectJoints)
                    StatusPill(
                      label: l10n.impactLow,
                      color: colors.readinessGreen,
                      icon: Icons.health_and_safety_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (result.cardioSuggestions.isNotEmpty) ...<Widget>[
                SectionCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: colors.cardioAccent.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.directions_run_rounded,
                            color: colors.cardioAccent,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.scannerCardioSectionTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CardioPage(
                                    cardioRepository: _cardioRepository,
                                  ),
                                ),
                              );
                            },
                            child: Text(l10n.scannerLogCardioBtn),
                          ),
                        ],
                      ),
                      Text(
                        l10n.scannerCardioSectionDesc,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: result.cardioSuggestions
                            .map(
                              (c) => StatusPill(
                                label:
                                    '${c.cardioType.localizedLabel(l10n)} · ${c.suggestedMinutes} min',
                                color: colors.cardioAccent,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (_reviewItems.isNotEmpty) ...<Widget>[
                TextField(
                  controller: _routineNameController,
                  decoration: InputDecoration(
                    labelText: l10n.workoutRoutineNameLabel,
                    filled: true,
                    fillColor: colorScheme.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SectionHeader(
                  title: l10n.scannerExercisesSectionTitle(_reviewItems.length),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < _reviewItems.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  _ScannedExerciseReviewCard(
                    item: _reviewItems[i],
                    langCode: langCode,
                    weightUnit: _weightUnit,
                    onToggleIncluded: (val) {
                      setState(() => _reviewItems[i].included = val);
                    },
                    onChangeExercise: () => _swapMappedExercise(i),
                    onInspectTechnique: () => ExerciseDetailSheet.show(
                      context,
                      _reviewItems[i].exercise,
                    ),
                    onDecrementSets: () {
                      if (_reviewItems[i].targetSets > 1) {
                        setState(() => _reviewItems[i].targetSets--);
                      }
                    },
                    onIncrementSets: () {
                      if (_reviewItems[i].targetSets < 10) {
                        setState(() => _reviewItems[i].targetSets++);
                      }
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
        if (_reviewItems.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: selectedCount == 0 || _isSaving
                      ? null
                      : _createRoutine,
                  icon: const Icon(Icons.bookmark_added_outlined, size: 18),
                  label: Text(
                    '${l10n.scannerCreateRoutineBtn} ($selectedCount)',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScannedExerciseReviewCard extends StatelessWidget {
  const _ScannedExerciseReviewCard({
    required this.item,
    required this.langCode,
    required this.weightUnit,
    required this.onToggleIncluded,
    required this.onChangeExercise,
    required this.onInspectTechnique,
    required this.onDecrementSets,
    required this.onIncrementSets,
  });

  final _ReviewableScannedItem item;
  final String langCode;
  final WeightUnit weightUnit;
  final ValueChanged<bool> onToggleIncluded;
  final VoidCallback onChangeExercise;
  final VoidCallback onInspectTechnique;
  final VoidCallback onDecrementSets;
  final VoidCallback onIncrementSets;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Checkbox(
                value: item.included,
                onChanged: (v) => onToggleIncluded(v ?? true),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.exercise.localizedName(langCode),
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.scannerDetectedTag(item.detectedLabel),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.adjustedForJointSafety) ...<Widget>[
                      const SizedBox(height: 4),
                      StatusPill(
                        label: l10n.scannerJointSafeAdjusted,
                        color: colors.readinessGreen,
                        icon: Icons.health_and_safety_outlined,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.activeWorkoutTechniqueTooltip,
                onPressed: onInspectTechnique,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: 19,
                  color: colorScheme.primary,
                ),
              ),
              TextButton(
                onPressed: onChangeExercise,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: Text(l10n.scannerSwapExerciseBtn),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              IconButton(
                onPressed: onDecrementSets,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_circle_outline, size: 18),
              ),
              Text(
                l10n.commonSetsCount(item.targetSets),
                style: theme.textTheme.labelMedium,
              ),
              IconButton(
                onPressed: onIncrementSets,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_circle_outline, size: 18),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: item.repsController,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: l10n.activeWorkoutColReps,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: item.weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: l10n.scannerDefaultWeightLabel,
                    suffixText: weightUnit.label,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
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

class _ReviewableScannedItem {
  _ReviewableScannedItem({
    required this.detectedLabel,
    required this.exercise,
    required this.targetSets,
    required String targetReps,
    required double defaultWeightKg,
    required WeightUnit weightUnit,
    required this.confidence,
    required this.adjustedForJointSafety,
  }) : repsController = TextEditingController(text: targetReps),
       weightController = TextEditingController(
         text: WeightUnitFormatter.formatNumber(defaultWeightKg, weightUnit),
       );

  factory _ReviewableScannedItem.fromMatch(
    ScannedExerciseMatch match, {
    required WeightUnit weightUnit,
  }) {
    return _ReviewableScannedItem(
      detectedLabel: match.detectedLabel,
      exercise: match.exercise,
      targetSets: match.targetSets,
      targetReps: match.targetReps,
      defaultWeightKg: match.defaultWeightKg,
      weightUnit: weightUnit,
      confidence: match.confidence,
      adjustedForJointSafety: match.adjustedForJointSafety,
    );
  }

  final String detectedLabel;
  Exercise exercise;
  int targetSets;
  final double confidence;
  final bool adjustedForJointSafety;
  bool included = true;
  final TextEditingController repsController;
  final TextEditingController weightController;

  ScannedExerciseMatch toMatch({required WeightUnit weightUnit}) {
    final reps = repsController.text.trim().isEmpty
        ? '10-12'
        : repsController.text.trim();
    final parsedDisplay =
        double.tryParse(weightController.text.trim().replaceAll(',', '.')) ??
        0.0;
    final weightKg = WeightUnitFormatter.displayToKg(parsedDisplay, weightUnit);
    return ScannedExerciseMatch(
      detectedLabel: detectedLabel,
      exercise: exercise,
      targetSets: targetSets,
      targetReps: reps,
      defaultWeightKg: weightKg,
      confidence: confidence,
      adjustedForJointSafety: adjustedForJointSafety,
    );
  }

  void dispose() {
    repsController.dispose();
    weightController.dispose();
  }
}
