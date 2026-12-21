import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/exercise.dart';
import '../../domain/exercise_adaptation_service.dart';
import 'exercise_detail_sheet.dart';

/// Bloque de sugerencias de ejercicios complementarios (1-2) con botón "Agregar".
class ComplementarySuggestionsCard extends StatelessWidget {
  const ComplementarySuggestionsCard({
    super.key,
    required this.suggestions,
    required this.onAdd,
    this.title,
  });

  final List<ComplementarySuggestion> suggestions;
  final ValueChanged<Exercise> onAdd;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      borderColor: colors.mobilityAccent.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.balance_rounded,
                size: 19,
                color: colors.mobilityAccent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title ?? l10n.complementaryDefaultTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              StatusPill(
                label: l10n.complementaryBadge,
                color: colors.mobilityAccent,
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < suggestions.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => ExerciseDetailSheet.show(
                      context,
                      suggestions[i].exercise,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          suggestions[i].exercise.name,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          suggestions[i].rationale,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${suggestions[i].exercise.primaryMuscle.localizedLabel(l10n)} · ${suggestions[i].exercise.equipment.localizedLabel(l10n)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => onAdd(suggestions[i].exercise),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: Text(l10n.commonAdd),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
