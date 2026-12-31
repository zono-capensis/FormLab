import 'package:material_ui/material_ui.dart';

import '../../../../core/ai/gemini_coach_service.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/weekly_training_summary.dart';

/// Tarjeta **"Análisis semanal con IA"** para la pestaña `Progress`.
///
/// - Si no hay API Key de Gemini configurada, ofrece acceso directo a Ajustes → Coach IA.
/// - Si hay API Key configurada, permite previsualizar exactamente el JSON anónimo que se
///   enviará ("Ver datos enviados"), generar el análisis estructurado de 4 bloques y mostrar
///   el último análisis almacenado en caché local para evitar consumo innecesario de tokens.
class WeeklyAiAnalysisCard extends StatelessWidget {
  const WeeklyAiAnalysisCard({
    super.key,
    required this.hasApiKey,
    required this.summary,
    required this.isGenerating,
    required this.onGenerate,
    required this.onOpenAiSettings,
    this.cachedAnalysis,
    this.errorReason,
  });

  final bool hasApiKey;
  final WeeklyTrainingSummary summary;
  final bool isGenerating;
  final VoidCallback onGenerate;
  final VoidCallback onOpenAiSettings;
  final WeeklyAiAnalysis? cachedAnalysis;
  final String? errorReason;

  Future<void> _showDataPreview(BuildContext context) async {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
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
                        Icon(
                          Icons.shield_outlined,
                          color: colors.readinessGreen,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.weeklyAiPreviewTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.commonClose,
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.readinessGreen.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colors.readinessGreen.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.weeklyAiPreviewPrivacyNote,
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colors.cardBorder),
                          ),
                          child: SelectableText(
                            summary.toPrettyJson(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatTimestamp(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm · $hh:$min';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(16),
      borderColor: colorScheme.primary.withValues(alpha: 0.38),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.weeklyAiTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.weeklyAiSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasApiKey) ...<Widget>[
            Text(
              l10n.weeklyAiNoKeyDesc,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: onOpenAiSettings,
                icon: const Icon(Icons.key_rounded, size: 18),
                label: Text(l10n.weeklyAiOpenSettingsBtn),
              ),
            ),
          ] else ...<Widget>[
            if (!summary.hasWorkouts) ...<Widget>[
              Text(
                l10n.weeklyAiNoWorkoutsHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isGenerating ? null : onGenerate,
                    icon: isGenerating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            cachedAnalysis == null
                                ? Icons.auto_awesome_rounded
                                : Icons.refresh_rounded,
                            size: 18,
                          ),
                    label: Text(
                      isGenerating
                          ? l10n.weeklyAiGeneratingBtn
                          : (cachedAnalysis == null
                                ? l10n.weeklyAiGenerateBtn
                                : l10n.weeklyAiRefreshBtn),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _showDataPreview(context),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: Text(l10n.weeklyAiPreviewDataBtn),
                ),
              ],
            ),
            if (isGenerating) ...<Widget>[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ],
            if (errorReason != null && errorReason!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.readinessRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.readinessRed.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  l10n.weeklyAiErrorPrefix(errorReason!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.readinessRed,
                  ),
                ),
              ),
            ],
            if (cachedAnalysis == null && !isGenerating) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                l10n.weeklyAiEmptyHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            if (cachedAnalysis != null) ...<Widget>[
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.weeklyAiCachedMeta(
                        cachedAnalysis!.modelUsed,
                        _formatTimestamp(cachedAnalysis!.generatedAt),
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _AnalysisBlock(
                icon: Icons.check_circle_outline_rounded,
                accentColor: colors.readinessGreen,
                title: l10n.weeklyAiBlock1Title,
                body: cachedAnalysis!.weekSummary,
              ),
              const SizedBox(height: 10),
              _AnalysisBlock(
                icon: Icons.track_changes_rounded,
                accentColor: colors.readinessYellow,
                title: l10n.weeklyAiBlock2Title,
                body: cachedAnalysis!.attentionPoints,
              ),
              const SizedBox(height: 10),
              _AnalysisBlock(
                icon: Icons.tune_rounded,
                accentColor: colorScheme.primary,
                title: l10n.weeklyAiBlock3Title,
                body: cachedAnalysis!.suggestedAdjustments,
              ),
              const SizedBox(height: 10),
              _AnalysisBlock(
                icon: Icons.flag_outlined,
                accentColor: colorScheme.secondary,
                title: l10n.weeklyAiBlock4Title,
                body: cachedAnalysis!.nextWeekFocus,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.weeklyAiAdvisoryNote,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AnalysisBlock extends StatelessWidget {
  const _AnalysisBlock({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 17, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: theme.textTheme.bodySmall?.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}
