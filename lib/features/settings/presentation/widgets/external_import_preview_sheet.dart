import 'package:material_ui/material_ui.dart';

import '../../../../core/backup/external_workout_importer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../workout/data/exercise_repository.dart';
import '../../../workout/presentation/widgets/exercise_picker_sheet.dart';

/// Confirmación final del usuario tras revisar unidad de peso y emparejamientos.
class ExternalImportConfirmation {
  const ExternalImportConfirmation({
    required this.weightUnit,
    required this.mappingsBySourceName,
  });

  final WeightUnit weightUnit;
  final Map<String, ExternalExerciseMapping> mappingsBySourceName;
}

/// Vista previa interactiva para revisar sesiones detectadas desde Hevy o Strong,
/// elegir unidad `kg/lb` y vincular ejercicios nuevos o crearlos como propios.
class ExternalImportPreviewSheet extends StatefulWidget {
  const ExternalImportPreviewSheet({
    super.key,
    required this.preview,
    this.exerciseRepository,
  });

  final ExternalImportPreview preview;
  final ExerciseRepository? exerciseRepository;

  static Future<ExternalImportConfirmation?> show(
    BuildContext context, {
    required ExternalImportPreview preview,
    ExerciseRepository? exerciseRepository,
  }) {
    return showModalBottomSheet<ExternalImportConfirmation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExternalImportPreviewSheet(
        preview: preview,
        exerciseRepository: exerciseRepository,
      ),
    );
  }

  @override
  State<ExternalImportPreviewSheet> createState() =>
      _ExternalImportPreviewSheetState();
}

class _ExternalImportPreviewSheetState
    extends State<ExternalImportPreviewSheet> {
  late WeightUnit _selectedUnit;
  late Map<String, ExternalExerciseMapping> _mappings;

  @override
  void initState() {
    super.initState();
    _selectedUnit = widget.preview.detectedWeightUnit;
    _mappings = <String, ExternalExerciseMapping>{
      for (final m in widget.preview.exerciseMappings) m.sourceName: m,
    };
  }

  int get _matchedCount => _mappings.values.where((m) => m.isLinked).length;

  int get _customCount =>
      _mappings.values.where((m) => m.createAsCustom).length;

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _linkExercise(ExternalExerciseMapping mapping) async {
    final picked = await ExercisePickerSheet.show(
      context,
      repository: widget.exerciseRepository,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _mappings[mapping.sourceName] = mapping.linkTo(picked);
    });
  }

  void _setAsCustom(ExternalExerciseMapping mapping) {
    setState(() {
      _mappings[mapping.sourceName] = mapping.markAsCustom();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final langCode = Localizations.localeOf(context).languageCode;
    final preview = widget.preview;

    final earliest = preview.earliestDate;
    final latest = preview.latestDate;
    final dateRangeText = earliest != null && latest != null
        ? (_formatDate(earliest) == _formatDate(latest)
              ? _formatDate(earliest)
              : '${_formatDate(earliest)} → ${_formatDate(latest)}')
        : '-';

    final orderedMappings = _mappings.values.toList()
      ..sort((a, b) {
        if (a.createAsCustom != b.createAsCustom) {
          return a.createAsCustom ? -1 : 1;
        }
        return b.occurrencesCount.compareTo(a.occurrencesCount);
      });

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: colors.cardBorder),
              left: BorderSide(color: colors.cardBorder),
              right: BorderSide(color: colors.cardBorder),
            ),
          ),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.csvImportPreviewTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          StatusPill(
                            label: l10n.csvImportSourceBadge(
                              preview.source.displayName,
                            ),
                            color: colorScheme.primary,
                            icon: Icons.upload_file_outlined,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.commonClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  children: <Widget>[
                    SectionCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              StatusPill(
                                label: l10n.csvImportStatSessions(
                                  preview.sessions.length,
                                ),
                                color: colorScheme.primary,
                              ),
                              StatusPill(
                                label: l10n.csvImportStatSets(
                                  preview.totalSets,
                                ),
                                color: colorScheme.secondary,
                              ),
                              StatusPill(
                                label: l10n.csvImportStatMatched(_matchedCount),
                                color: colors.readinessGreen,
                              ),
                              if (_customCount > 0)
                                StatusPill(
                                  label: l10n.csvImportStatNew(_customCount),
                                  color: colors.readinessYellow,
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.date_range_outlined,
                                size: 16,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  l10n.csvImportDateRange(dateRangeText),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.csvImportWeightUnitTitle,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            preview.unitDetectedFromHeader
                                ? l10n.csvImportWeightUnitAutoHint(
                                    preview.detectedWeightUnit.label,
                                  )
                                : l10n.csvImportWeightUnitManualHint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<WeightUnit>(
                              segments: const <ButtonSegment<WeightUnit>>[
                                ButtonSegment<WeightUnit>(
                                  value: WeightUnit.kg,
                                  label: Text('kg'),
                                ),
                                ButtonSegment<WeightUnit>(
                                  value: WeightUnit.lb,
                                  label: Text('lb'),
                                ),
                              ],
                              selected: <WeightUnit>{_selectedUnit},
                              onSelectionChanged: (selection) {
                                setState(() => _selectedUnit = selection.first);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SectionHeader(
                      title: l10n.csvImportExercisesHeader(
                        orderedMappings.length,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (
                      var i = 0;
                      i < orderedMappings.length;
                      i++
                    ) ...<Widget>[
                      if (i > 0) const SizedBox(height: 8),
                      _ExerciseMappingCard(
                        mapping: orderedMappings[i],
                        langCode: langCode,
                        onLink: () => _linkExercise(orderedMappings[i]),
                        onMarkCustom: () => _setAsCustom(orderedMappings[i]),
                      ),
                    ],
                  ],
                ),
              ),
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
                      onPressed: () {
                        Navigator.of(context).pop(
                          ExternalImportConfirmation(
                            weightUnit: _selectedUnit,
                            mappingsBySourceName: _mappings,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(
                        l10n.csvImportConfirmBtn(preview.sessions.length),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ExerciseMappingCard extends StatelessWidget {
  const _ExerciseMappingCard({
    required this.mapping,
    required this.langCode,
    required this.onLink,
    required this.onMarkCustom,
  });

  final ExternalExerciseMapping mapping;
  final String langCode;
  final VoidCallback onLink;
  final VoidCallback onMarkCustom;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final isLinked = mapping.isLinked;

    return SectionCard(
      padding: const EdgeInsets.all(12),
      borderColor: isLinked
          ? colors.cardBorder
          : colors.readinessYellow.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  mapping.sourceName,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: isLinked
                    ? l10n.csvImportBadgeMatched
                    : l10n.csvImportBadgeNewCustom,
                color: isLinked
                    ? colors.readinessGreen
                    : colors.readinessYellow,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isLinked
                ? l10n.csvImportLinkedTarget(
                    mapping.matchedExercise!.localizedName(langCode),
                  )
                : l10n.csvImportWillCreateCustom,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                l10n.csvImportStatSets(mapping.occurrencesCount),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onLink,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.link_rounded, size: 16),
                label: Text(l10n.csvImportLinkBtn),
              ),
              if (isLinked)
                TextButton(
                  onPressed: onMarkCustom,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(l10n.csvImportMakeCustomBtn),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
