import 'dart:io';
import 'dart:math' as math;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/body_measurement.dart';

enum _BodyTrackingTab { measurements, photos }

/// Sección neutral y sin juicios de **Medidas y progreso corporal** dentro de Progreso.
///
/// Incluye dos sub-vistas limpias:
/// - **Medidas:** formulario rápido opcional, gráfica de tendencia y registro cronológico.
/// - **Fotos privadas:** captura/importación en almacenamiento interno privado,
///   comparación lado a lado por ángulo (`front`, `side`, `back`) y borrado completo.
class BodyTrackingSection extends StatefulWidget {
  const BodyTrackingSection({
    super.key,
    required this.measurements,
    required this.photos,
    required this.weightUnit,
    required this.onAddMeasurement,
    required this.onDeleteMeasurement,
    required this.onImportPhoto,
    required this.onDeletePhoto,
  });

  final List<BodyMeasurement> measurements;
  final List<ProgressPhoto> photos;
  final WeightUnit weightUnit;
  final Future<void> Function(BodyMeasurement measurement) onAddMeasurement;
  final Future<void> Function(BodyMeasurement measurement) onDeleteMeasurement;
  final Future<void> Function(ImageSource source, ProgressPhotoAngle angle)
  onImportPhoto;
  final Future<void> Function(ProgressPhoto photo) onDeletePhoto;

  @override
  State<BodyTrackingSection> createState() => _BodyTrackingSectionState();
}

class _BodyTrackingSectionState extends State<BodyTrackingSection> {
  _BodyTrackingTab _activeTab = _BodyTrackingTab.measurements;
  BodyMeasurementField _selectedMetric = BodyMeasurementField.weightKg;
  ProgressPhotoAngle _selectedAngle = ProgressPhotoAngle.front;

  int? _compareLeftPhotoId;
  int? _compareRightPhotoId;
  bool _importingPhoto = false;

  Future<void> _openAddMeasurementSheet() async {
    final result = await showModalBottomSheet<BodyMeasurement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BodyMeasurementFormSheet(weightUnit: widget.weightUnit),
    );
    if (result == null || !mounted) {
      return;
    }
    await widget.onAddMeasurement(result);
  }

  Future<void> _confirmDeleteMeasurement(BodyMeasurement item) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bodyMeasurementDeleteTitle),
        content: Text(
          l10n.bodyMeasurementDeleteConfirm(_formatDate(item.recordedAt)),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.onDeleteMeasurement(item);
    }
  }

  Future<void> _handleImportPhoto(ImageSource source) async {
    if (_importingPhoto) {
      return;
    }
    setState(() => _importingPhoto = true);
    try {
      await widget.onImportPhoto(source, _selectedAngle);
    } finally {
      if (mounted) {
        setState(() => _importingPhoto = false);
      }
    }
  }

  Future<void> _confirmDeletePhoto(ProgressPhoto photo) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bodyPhotoDeleteTitle),
        content: Text(l10n.bodyPhotoDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.onDeletePhoto(photo);
    }
  }

  static String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _formatShortDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m';
  }

  String _formatMetricValue(double rawValue, BodyMeasurementField field) {
    return switch (field) {
      BodyMeasurementField.weightKg => WeightUnitFormatter.formatWithUnit(
        rawValue,
        widget.weightUnit,
      ),
      BodyMeasurementField.bodyFatPercent => '${rawValue.toStringAsFixed(1)}%',
      _ => '${WeightUnitFormatter.formatRawNumber(rawValue)} cm',
    };
  }

  double _displayNumericValue(double rawValue, BodyMeasurementField field) {
    if (field == BodyMeasurementField.weightKg) {
      return WeightUnitFormatter.kgToDisplay(rawValue, widget.weightUnit);
    }
    return rawValue;
  }

  String _metricUnitSuffix(BodyMeasurementField field) {
    return switch (field) {
      BodyMeasurementField.weightKg => widget.weightUnit.label,
      BodyMeasurementField.bodyFatPercent => '%',
      _ => 'cm',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.straighten_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.bodyTrackingSectionTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.bodyTrackingSectionSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<_BodyTrackingTab>(
              segments: <ButtonSegment<_BodyTrackingTab>>[
                ButtonSegment<_BodyTrackingTab>(
                  value: _BodyTrackingTab.measurements,
                  icon: const Icon(Icons.show_chart_rounded, size: 17),
                  label: Text(l10n.bodyTrackingTabMeasurements),
                ),
                ButtonSegment<_BodyTrackingTab>(
                  value: _BodyTrackingTab.photos,
                  icon: const Icon(Icons.photo_library_outlined, size: 17),
                  label: Text(l10n.bodyTrackingTabPhotos),
                ),
              ],
              selected: <_BodyTrackingTab>{_activeTab},
              onSelectionChanged: (selection) {
                setState(() => _activeTab = selection.first);
              },
            ),
          ),
          const SizedBox(height: 14),
          if (_activeTab == _BodyTrackingTab.measurements)
            _buildMeasurementsView(context, l10n)
          else
            _buildPhotosView(context, l10n),
        ],
      ),
    );
  }

  Widget _buildMeasurementsView(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Puntos ordenados cronológicamente (más antiguo -> más reciente) para la gráfica.
    final trendPoints = <_TrendPoint>[];
    for (final entry in widget.measurements.reversed) {
      final raw = entry.valueForField(_selectedMetric);
      if (raw != null) {
        trendPoints.add(
          _TrendPoint(
            date: entry.recordedAt,
            label: _formatShortDate(entry.recordedAt),
            value: _displayNumericValue(raw, _selectedMetric),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _openAddMeasurementSheet,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(l10n.bodyMeasurementAddBtn),
          ),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<BodyMeasurementField>(
          initialValue: _selectedMetric,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.bodyMeasurementTrendMetricLabel,
            filled: true,
            fillColor: colorScheme.surfaceContainerHigh,
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
          ),
          items: BodyMeasurementField.values
              .map(
                (field) => DropdownMenuItem<BodyMeasurementField>(
                  value: field,
                  child: Text(
                    '${field.localizedLabel(l10n)} (${_metricUnitSuffix(field)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedMetric = value);
            }
          },
        ),
        const SizedBox(height: 12),
        if (trendPoints.length < 2)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              trendPoints.isEmpty
                  ? l10n.bodyMeasurementChartEmpty
                  : l10n.bodyMeasurementChartSingle(
                      '${WeightUnitFormatter.formatRawNumber(trendPoints.first.value)} ${_metricUnitSuffix(_selectedMetric)}',
                    ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          SizedBox(
            height: 175,
            width: double.infinity,
            child: CustomPaint(
              painter: _NeutralTrendChartPainter(
                points: trendPoints,
                lineColor: colorScheme.primary,
                gridColor: colorScheme.outlineVariant.withValues(alpha: 0.5),
                labelStyle: theme.textTheme.labelSmall!.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
                valueStyle: theme.textTheme.labelSmall!.copyWith(
                  color: colorScheme.onSurface,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          l10n.bodyMeasurementHistoryTitle,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (widget.measurements.isEmpty)
          Text(
            l10n.bodyMeasurementHistoryEmpty,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          Column(
            children: <Widget>[
              for (
                var i = 0;
                i < widget.measurements.length && i < 12;
                i++
              ) ...<Widget>[
                if (i > 0) const SizedBox(height: 8),
                _MeasurementHistoryTile(
                  measurement: widget.measurements[i],
                  formatDate: _formatDate,
                  formatValue: _formatMetricValue,
                  onDelete: () =>
                      _confirmDeleteMeasurement(widget.measurements[i]),
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildPhotosView(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final anglePhotos = widget.photos
        .where((p) => p.angle == _selectedAngle)
        .toList(growable: false);

    ProgressPhoto? leftPhoto;
    ProgressPhoto? rightPhoto;
    if (anglePhotos.length >= 2) {
      rightPhoto =
          anglePhotos.where((p) => p.id == _compareRightPhotoId).firstOrNull ??
          anglePhotos.first;
      leftPhoto =
          anglePhotos.where((p) => p.id == _compareLeftPhotoId).firstOrNull ??
          anglePhotos.last;
      if (leftPhoto.id == rightPhoto.id && anglePhotos.length >= 2) {
        leftPhoto = anglePhotos.last;
        rightPhoto = anglePhotos.first;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.bodyPhotoPrivacyNote,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ProgressPhotoAngle>(
            segments: ProgressPhotoAngle.values
                .map(
                  (angle) => ButtonSegment<ProgressPhotoAngle>(
                    value: angle,
                    label: Text(angle.localizedLabel(l10n)),
                  ),
                )
                .toList(growable: false),
            selected: <ProgressPhotoAngle>{_selectedAngle},
            onSelectionChanged: (selection) {
              setState(() {
                _selectedAngle = selection.first;
                _compareLeftPhotoId = null;
                _compareRightPhotoId = null;
              });
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.icon(
                onPressed: _importingPhoto
                    ? null
                    : () => _handleImportPhoto(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(l10n.bodyPhotoTakeBtn),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _importingPhoto
                    ? null
                    : () => _handleImportPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(l10n.bodyPhotoGalleryBtn),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (anglePhotos.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              l10n.bodyPhotoEmptyAngle(_selectedAngle.localizedLabel(l10n)),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else ...<Widget>[
          if (anglePhotos.length >= 2 &&
              leftPhoto != null &&
              rightPhoto != null) ...<Widget>[
            Text(l10n.bodyPhotoCompareTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _ComparePhotoSlot(
                    label: l10n.bodyPhotoDateALabel,
                    selected: leftPhoto,
                    options: anglePhotos,
                    formatDate: _formatDate,
                    onSelect: (id) => setState(() => _compareLeftPhotoId = id),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ComparePhotoSlot(
                    label: l10n.bodyPhotoDateBLabel,
                    selected: rightPhoto,
                    options: anglePhotos,
                    formatDate: _formatDate,
                    onSelect: (id) => setState(() => _compareRightPhotoId = id),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ] else ...<Widget>[
            Text(
              l10n.bodyPhotoNeedTwoHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            l10n.bodyPhotoSavedListTitle(anglePhotos.length),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < anglePhotos.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _SavedPhotoRow(
              photo: anglePhotos[i],
              formattedDate: _formatDate(anglePhotos[i].recordedAt),
              angleLabel: anglePhotos[i].angle.localizedLabel(l10n),
              onDelete: () => _confirmDeletePhoto(anglePhotos[i]),
            ),
          ],
        ],
      ],
    );
  }
}

class _MeasurementHistoryTile extends StatelessWidget {
  const _MeasurementHistoryTile({
    required this.measurement,
    required this.formatDate,
    required this.formatValue,
    required this.onDelete,
  });

  final BodyMeasurement measurement;
  final String Function(DateTime) formatDate;
  final String Function(double, BodyMeasurementField) formatValue;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final entries = <String>[];
    for (final field in BodyMeasurementField.values) {
      final value = measurement.valueForField(field);
      if (value != null) {
        entries.add(
          '${field.localizedLabel(l10n)}: ${formatValue(value, field)}',
        );
      }
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                formatDate(measurement.recordedAt),
                style: theme.textTheme.labelLarge,
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.commonDelete,
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (entries.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: entries
                  .map(
                    (text) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      child: Text(
                        text,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
          if (measurement.notes != null &&
              measurement.notes!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              measurement.notes!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparePhotoSlot extends StatelessWidget {
  const _ComparePhotoSlot({
    required this.label,
    required this.selected,
    required this.options,
    required this.formatDate,
    required this.onSelect,
  });

  final String label;
  final ProgressPhoto selected;
  final List<ProgressPhoto> options;
  final String Function(DateTime) formatDate;
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DropdownButtonFormField<int>(
          initialValue: selected.id,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            filled: true,
            fillColor: colorScheme.surfaceContainerHigh,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          items: options
              .map(
                (photo) => DropdownMenuItem<int>(
                  value: photo.id,
                  child: Text(
                    formatDate(photo.recordedAt),
                    style: theme.textTheme.labelSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: onSelect,
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 3 / 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              color: colorScheme.surfaceContainerHigh,
              child: Image.file(
                File(selected.localPath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SavedPhotoRow extends StatelessWidget {
  const _SavedPhotoRow({
    required this.photo,
    required this.formattedDate,
    required this.angleLabel,
    required this.onDelete,
  });

  final ProgressPhoto photo;
  final String formattedDate;
  final String angleLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Image.file(
                File(photo.localPath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: colorScheme.surfaceContainer,
                  child: Icon(
                    Icons.photo_outlined,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(formattedDate, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  angleLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.commonDelete,
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyMeasurementFormSheet extends StatefulWidget {
  const _BodyMeasurementFormSheet({required this.weightUnit});

  final WeightUnit weightUnit;

  @override
  State<_BodyMeasurementFormSheet> createState() =>
      _BodyMeasurementFormSheetState();
}

class _BodyMeasurementFormSheetState extends State<_BodyMeasurementFormSheet> {
  final TextEditingController _weightCtrl = TextEditingController();
  final TextEditingController _bodyFatCtrl = TextEditingController();
  final TextEditingController _waistCtrl = TextEditingController();
  final TextEditingController _chestCtrl = TextEditingController();
  final TextEditingController _hipCtrl = TextEditingController();
  final TextEditingController _neckCtrl = TextEditingController();
  final TextEditingController _armLeftCtrl = TextEditingController();
  final TextEditingController _armRightCtrl = TextEditingController();
  final TextEditingController _thighLeftCtrl = TextEditingController();
  final TextEditingController _thighRightCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();

  DateTime _recordedAt = DateTime.now();
  String? _validationError;

  @override
  void dispose() {
    _weightCtrl.dispose();
    _bodyFatCtrl.dispose();
    _waistCtrl.dispose();
    _chestCtrl.dispose();
    _hipCtrl.dispose();
    _neckCtrl.dispose();
    _armLeftCtrl.dispose();
    _armRightCtrl.dispose();
    _thighLeftCtrl.dispose();
    _thighRightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double? _parsePositive(TextEditingController ctrl) {
    final raw = ctrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed <= 0) {
      return null;
    }
    return parsed;
  }

  void _submit() {
    final rawWeight = _parsePositive(_weightCtrl);
    final weightKg = rawWeight != null
        ? WeightUnitFormatter.displayToKg(rawWeight, widget.weightUnit)
        : null;
    final notes = _notesCtrl.text.trim();

    final measurement = BodyMeasurement(
      recordedAt: _recordedAt,
      weightKg: weightKg,
      bodyFatPercent: _parsePositive(_bodyFatCtrl),
      waistCm: _parsePositive(_waistCtrl),
      chestCm: _parsePositive(_chestCtrl),
      armLeftCm: _parsePositive(_armLeftCtrl),
      armRightCm: _parsePositive(_armRightCtrl),
      thighLeftCm: _parsePositive(_thighLeftCtrl),
      thighRightCm: _parsePositive(_thighRightCtrl),
      hipCm: _parsePositive(_hipCtrl),
      neckCm: _parsePositive(_neckCtrl),
      notes: notes.isEmpty ? null : notes,
    );

    if (!measurement.hasAnyMetric && measurement.notes == null) {
      setState(() {
        _validationError = context.l10n.bodyMeasurementAtLeastOneError;
      });
      return;
    }

    Navigator.of(context).pop(measurement);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _recordedAt,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() {
        _recordedAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _recordedAt.hour,
          _recordedAt.minute,
        );
      });
    }
  }

  Widget _numericField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) {
        if (_validationError != null) {
          setState(() => _validationError = null);
        }
      },
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: colors.cardBorder),
            left: BorderSide(color: colors.cardBorder),
            right: BorderSide(color: colors.cardBorder),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.bodyMeasurementFormTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                l10n.bodyMeasurementFormOptionalHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(_BodyTrackingSectionState._formatDate(_recordedAt)),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _numericField(
                      _weightCtrl,
                      '${l10n.bodyMetricWeight} (${widget.weightUnit.label})',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numericField(
                      _bodyFatCtrl,
                      '${l10n.bodyMetricBodyFat} (%)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _numericField(
                      _waistCtrl,
                      '${l10n.bodyMetricWaist} (cm)',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numericField(
                      _chestCtrl,
                      '${l10n.bodyMetricChest} (cm)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _numericField(
                      _hipCtrl,
                      '${l10n.bodyMetricHip} (cm)',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numericField(
                      _neckCtrl,
                      '${l10n.bodyMetricNeck} (cm)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _numericField(
                      _armLeftCtrl,
                      '${l10n.bodyMetricArmLeft} (cm)',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numericField(
                      _armRightCtrl,
                      '${l10n.bodyMetricArmRight} (cm)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _numericField(
                      _thighLeftCtrl,
                      '${l10n.bodyMetricThighLeft} (cm)',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _numericField(
                      _thighRightCtrl,
                      '${l10n.bodyMetricThighRight} (cm)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.bodyMeasurementNotesLabel,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (_validationError != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _validationError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(l10n.commonSave),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrendPoint {
  const _TrendPoint({
    required this.date,
    required this.label,
    required this.value,
  });

  final DateTime date;
  final String label;
  final double value;
}

class _NeutralTrendChartPainter extends CustomPainter {
  _NeutralTrendChartPainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelStyle,
    required this.valueStyle,
  });

  final List<_TrendPoint> points;
  final Color lineColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final TextStyle valueStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) {
      return;
    }

    const topPadding = 22.0;
    const bottomPadding = 24.0;
    const leftPadding = 16.0;
    const rightPadding = 16.0;

    final chartWidth = math.max(1.0, size.width - leftPadding - rightPadding);
    final chartHeight = math.max(1.0, size.height - topPadding - bottomPadding);

    final values = points.map((p) => p.value).toList(growable: false);
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = maxVal - minVal;
    final yMin = span > 0 ? math.max(0.0, minVal - span * 0.2) : minVal - 2;
    final yMax = span > 0 ? maxVal + span * 0.2 : maxVal + 2;
    final safeRange = math.max(0.5, yMax - yMin);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPadding + chartHeight * (i / 3);
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );
    }

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = leftPadding + (chartWidth * i / (points.length - 1));
      final normalizedY = ((values[i] - yMin) / safeRange).clamp(0.0, 1.0);
      final y = topPadding + chartHeight * (1.0 - normalizedY);
      offsets.add(Offset(x, y));
    }

    final areaPath = Path()..moveTo(offsets.first.dx, topPadding + chartHeight);
    for (final offset in offsets) {
      areaPath.lineTo(offset.dx, offset.dy);
    }
    areaPath
      ..lineTo(offsets.last.dx, topPadding + chartHeight)
      ..close();

    final areaPaint = Paint()
      ..shader =
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              lineColor.withValues(alpha: 0.22),
              lineColor.withValues(alpha: 0.02),
            ],
          ).createShader(
            Rect.fromLTWH(leftPadding, topPadding, chartWidth, chartHeight),
          );
    canvas.drawPath(areaPath, areaPaint);

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < offsets.length; i++) {
      final offset = offsets[i];
      canvas.drawCircle(offset, 4.0, Paint()..color = lineColor);

      final showValue = points.length <= 6 || i == 0 || i == points.length - 1;
      if (showValue) {
        final formatted = WeightUnitFormatter.formatRawNumber(values[i]);
        final vp = TextPainter(
          text: TextSpan(text: formatted, style: valueStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (offset.dx - vp.width / 2).clamp(0.0, size.width - vp.width);
        vp.paint(canvas, Offset(dx, math.max(0, offset.dy - 17)));
      }

      final showLabel =
          points.length <= 5 ||
          i == 0 ||
          i == points.length - 1 ||
          i == points.length ~/ 2;
      if (showLabel) {
        final lp = TextPainter(
          text: TextSpan(text: points[i].label, style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (offset.dx - lp.width / 2).clamp(0.0, size.width - lp.width);
        lp.paint(canvas, Offset(dx, size.height - bottomPadding + 7));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NeutralTrendChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.lineColor != lineColor;
  }
}
