import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/mesocycle.dart';

/// Tarjeta compacta de estado y control de mesociclo activo / pausado.
class MesocycleCard extends StatelessWidget {
  const MesocycleCard({
    super.key,
    required this.mesocycle,
    required this.onCreateOrEdit,
    this.onAdvanceWeek,
    this.onTogglePause,
    this.onRestart,
  });

  final Mesocycle? mesocycle;
  final VoidCallback onCreateOrEdit;
  final VoidCallback? onAdvanceWeek;
  final VoidCallback? onTogglePause;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final current = mesocycle;
    if (current == null) {
      return SectionCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.calendar_view_week_rounded,
                color: colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.mesocycleEmptyTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.mesocycleEmptyDesc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onCreateOrEdit,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(l10n.mesocycleCreateBtn),
            ),
          ],
        ),
      );
    }

    final isDeload = current.isDeloadWeek;
    final accentColor = !current.isActive
        ? colors.readinessNeutral
        : isDeload
            ? colors.readinessYellow
            : colorScheme.primary;

    final phaseLabel = !current.isActive
        ? l10n.mesocyclePhasePaused
        : isDeload
            ? l10n.mesocyclePhaseDeload
            : l10n.mesocyclePhaseAccumulation;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      borderColor: isDeload ? colors.readinessYellow.withValues(alpha: 0.5) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isDeload
                    ? Icons.spa_outlined
                    : Icons.calendar_view_week_rounded,
                color: accentColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  current.name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusPill(
                label: phaseLabel,
                color: accentColor,
              ),
              IconButton(
                tooltip: l10n.commonEdit,
                onPressed: onCreateOrEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${l10n.mesocycleWeekProgress(current.currentWeek, current.totalWeeks)} · $phaseLabel',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: current.progressFraction,
              minHeight: 7,
              backgroundColor: colorScheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              if (onAdvanceWeek != null && current.isActive)
                FilledButton.tonalIcon(
                  onPressed: onAdvanceWeek,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.skip_next_rounded, size: 16),
                  label: Text(l10n.mesocycleAdvanceWeekBtn),
                ),
              if (onTogglePause != null)
                OutlinedButton.icon(
                  onPressed: onTogglePause,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: Icon(
                    current.isActive
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 16,
                  ),
                  label: Text(
                    current.isActive
                        ? l10n.mesocyclePauseBtn
                        : l10n.mesocycleResumeBtn,
                  ),
                ),
              if (onRestart != null)
                TextButton.icon(
                  onPressed: onRestart,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(l10n.mesocycleRestartBtn),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Diálogo ligero para crear o editar un mesociclo (4, 5 o 6 semanas + descarga).
class MesocycleConfigDialog extends StatefulWidget {
  const MesocycleConfigDialog({
    super.key,
    this.initial,
  });

  final Mesocycle? initial;

  static Future<Mesocycle?> show(
    BuildContext context, {
    Mesocycle? initial,
  }) {
    return showDialog<Mesocycle>(
      context: context,
      builder: (_) => MesocycleConfigDialog(initial: initial),
    );
  }

  @override
  State<MesocycleConfigDialog> createState() => _MesocycleConfigDialogState();
}

class _MesocycleConfigDialogState extends State<MesocycleConfigDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  int _totalWeeks = 5;
  bool _includeDeload = true;
  bool _initializedDefaultName = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _notesController = TextEditingController(text: widget.initial?.notes ?? '');
    _totalWeeks = widget.initial?.totalWeeks ?? 5;
    _includeDeload = widget.initial?.includeDeloadWeek ?? true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedDefaultName && _nameController.text.isEmpty) {
      _nameController.text = context.l10n.mesocycleDefaultName;
      _initializedDefaultName = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(l10n.mesocycleDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.mesocycleNameLabel,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.mesocycleWeeksLabel,
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: Mesocycle.standardWeekLengths
                  .map(
                    (weeks) => ChoiceChip(
                      label: Text('$weeks'),
                      selected: _totalWeeks == weeks,
                      onSelected: (_) => setState(() => _totalWeeks = weeks),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.mesocycleIncludeDeloadLabel,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Switch(
                  value: _includeDeload,
                  onChanged: (value) => setState(() => _includeDeload = value),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.mesocycleNotesLabel,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim().isEmpty
                ? l10n.mesocycleDefaultName
                : _nameController.text.trim();
            final notes = _notesController.text.trim();
            final existing = widget.initial;
            final currentWeek = existing != null
                ? existing.currentWeek.clamp(1, _totalWeeks)
                : 1;
            Navigator.of(context).pop(
              Mesocycle(
                id: existing?.id,
                name: name,
                totalWeeks: _totalWeeks,
                currentWeek: currentWeek,
                includeDeloadWeek: _includeDeload,
                startDate: existing?.startDate ?? DateTime.now(),
                isActive: true,
                notes: notes.isEmpty ? null : notes,
              ),
            );
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
