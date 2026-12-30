import 'package:material_ui/material_ui.dart';

import '../../../../core/ai/gemini_coach_service.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/exercise.dart';

/// Modal conversacional ligero para "Preguntar al Coach IA" (Gemini BYOK + fallback offline).
class AiCoachSheet extends StatefulWidget {
  const AiCoachSheet({
    super.key,
    required this.sessionTitle,
    required this.currentExercises,
    required this.catalog,
    this.coachService,
  });

  final String sessionTitle;
  final List<Exercise> currentExercises;
  final List<Exercise> catalog;
  final GeminiCoachService? coachService;

  static Future<void> show(
    BuildContext context, {
    required String sessionTitle,
    required List<Exercise> currentExercises,
    required List<Exercise> catalog,
    GeminiCoachService? coachService,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AiCoachSheet(
        sessionTitle: sessionTitle,
        currentExercises: currentExercises,
        catalog: catalog,
        coachService: coachService,
      ),
    );
  }

  @override
  State<AiCoachSheet> createState() => _AiCoachSheetState();
}

class _AiCoachSheetState extends State<AiCoachSheet> {
  late final GeminiCoachService _coachService;
  final TextEditingController _questionController = TextEditingController();

  bool _isLoading = false;
  CoachAdvice? _advice;

  @override
  void initState() {
    super.initState();
    _coachService = widget.coachService ?? GeminiCoachService();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _submit([String? overrideQuestion]) async {
    final query = (overrideQuestion ?? _questionController.text).trim();
    if (query.isEmpty || _isLoading) {
      return;
    }
    if (overrideQuestion != null) {
      _questionController.text = overrideQuestion;
    }

    setState(() {
      _isLoading = true;
    });

    final result = await _coachService.askSessionAdjustment(
      userQuestion: query,
      sessionTitle: widget.sessionTitle,
      currentExercises: widget.currentExercises,
      catalog: widget.catalog,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _isLoading = false;
      _advice = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final quickPrompts = <String>[
      l10n.coachQuickPrompt1,
      l10n.coachQuickPrompt2,
      l10n.coachQuickPrompt3,
    ];

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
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
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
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
                        Icons.auto_awesome_rounded,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.coachSheetTitle(widget.sessionTitle),
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              l10n.coachSheetSubtitle,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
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
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    children: <Widget>[
                      Text(
                        l10n.coachQuickPromptsLabel,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: quickPrompts
                            .map(
                              (prompt) => ActionChip(
                                label: Text(prompt),
                                onPressed: () => _submit(prompt),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _questionController,
                        maxLines: 2,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: l10n.coachInputLabel,
                          hintText: l10n.coachInputHint,
                          filled: true,
                          fillColor: colorScheme.surfaceContainer,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _isLoading ? null : () => _submit(),
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            _isLoading
                                ? l10n.coachSubmittingBtn
                                : l10n.coachSubmitBtn,
                          ),
                        ),
                      ),
                      if (_isLoading) ...<Widget>[
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(),
                      ],
                      if (_advice != null) ...<Widget>[
                        const SizedBox(height: 18),
                        SectionCard(
                          borderColor:
                              (_advice!.fromAi
                                      ? colorScheme.primary
                                      : colorScheme.secondary)
                                  .withValues(alpha: 0.45),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  StatusPill(
                                    label: _advice!.sourceLabel,
                                    color: _advice!.fromAi
                                        ? colorScheme.primary
                                        : colorScheme.secondary,
                                    icon: _advice!.fromAi
                                        ? Icons.auto_awesome_rounded
                                        : Icons.offline_bolt_outlined,
                                  ),
                                  if (_advice!.fromAi &&
                                      _advice!.modelUsed != null &&
                                      _advice!.modelUsed!.isNotEmpty)
                                    Text(
                                      _advice!.modelUsed!,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                              if (_advice!.statusNote != null) ...<Widget>[
                                const SizedBox(height: 8),
                                Text(
                                  _advice!.statusNote!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Text(
                                _advice!.message,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.medical_information_outlined,
                              size: 16,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.medicalDisclaimerBody,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
