import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/plate_calculator_service.dart';

/// Modal interactivo de calculadora de discos por lado para ejercicios con barra.
class PlateCalculatorModal extends StatefulWidget {
  const PlateCalculatorModal({
    super.key,
    required this.initialTargetWeightKg,
    this.initialBarWeightKg = 20.0,
    this.weightUnit = WeightUnit.kg,
    this.service = const PlateCalculatorService(),
  });

  final double initialTargetWeightKg;
  final double initialBarWeightKg;
  final WeightUnit weightUnit;
  final PlateCalculatorService service;

  static Future<double?> show(
    BuildContext context, {
    required double initialTargetWeightKg,
    double initialBarWeightKg = 20.0,
    WeightUnit weightUnit = WeightUnit.kg,
  }) {
    return showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PlateCalculatorModal(
        initialTargetWeightKg: initialTargetWeightKg,
        initialBarWeightKg: initialBarWeightKg,
        weightUnit: weightUnit,
      ),
    );
  }

  @override
  State<PlateCalculatorModal> createState() => _PlateCalculatorModalState();
}

class _PlateCalculatorModalState extends State<PlateCalculatorModal> {
  late final TextEditingController _targetController;
  late final TextEditingController _customBarController;

  double _targetWeightKg = 60.0;
  double _selectedBarKg = 20.0;
  bool _isCustomBar = false;

  @override
  void initState() {
    super.initState();
    _targetWeightKg = widget.initialTargetWeightKg > 0
        ? widget.initialTargetWeightKg
        : 60.0;
    _selectedBarKg = widget.initialBarWeightKg;
    _isCustomBar = !PlateCalculatorService.standardBarWeightsKg.contains(
      _selectedBarKg,
    );

    _targetController = TextEditingController(
      text: WeightUnitFormatter.formatNumber(
        _targetWeightKg,
        widget.weightUnit,
      ),
    );
    _customBarController = TextEditingController(
      text: WeightUnitFormatter.formatNumber(_selectedBarKg, widget.weightUnit),
    );
  }

  @override
  void dispose() {
    _targetController.dispose();
    _customBarController.dispose();
    super.dispose();
  }

  void _updateTarget(double nextKg) {
    final clamped = nextKg.clamp(0.0, 500.0);
    setState(() {
      _targetWeightKg = clamped;
      _targetController.text = WeightUnitFormatter.formatNumber(
        clamped,
        widget.weightUnit,
      );
    });
  }

  void _onTargetChanged(String raw) {
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (parsed != null && parsed >= 0) {
      setState(
        () => _targetWeightKg = WeightUnitFormatter.displayToKg(
          parsed,
          widget.weightUnit,
        ),
      );
    }
  }

  void _onCustomBarChanged(String raw) {
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (parsed != null && parsed >= 0) {
      setState(
        () => _selectedBarKg = WeightUnitFormatter.displayToKg(
          parsed,
          widget.weightUnit,
        ),
      );
    }
  }

  static String _formatKg(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    if ((value * 10) == (value * 10).roundToDouble()) {
      return value.toStringAsFixed(1);
    }
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final result = widget.service.calculate(
      targetWeightKg: _targetWeightKg,
      barWeightKg: _selectedBarKg,
    );
    final expandedPlates = result.expandedPlatesPerSide;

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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.plateCalcEyebrow,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.plateCalcTitle,
                          style: theme.textTheme.titleLarge,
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
              const SizedBox(height: 14),
              // Target weight input with quick +/- 2.5 kg steppers.
              Text(
                l10n.plateCalcTargetWeight,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => _updateTarget(_targetWeightKg - 2.5),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(56, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('-2.5'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _targetController,
                      onChanged: _onTargetChanged,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        suffixText: widget.weightUnit.label,
                        filled: true,
                        fillColor: colorScheme.surfaceContainer,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _updateTarget(_targetWeightKg + 2.5),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(56, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('+2.5'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Bar weight selector chips (20 / 15 / 10 / Custom).
              Text(
                l10n.plateCalcBarWeight,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final preset
                      in PlateCalculatorService.standardBarWeightsKg)
                    ChoiceChip(
                      label: Text(
                        WeightUnitFormatter.formatWithUnit(
                          preset,
                          widget.weightUnit,
                        ),
                      ),
                      selected: !_isCustomBar && _selectedBarKg == preset,
                      onSelected: (_) {
                        setState(() {
                          _isCustomBar = false;
                          _selectedBarKg = preset;
                        });
                      },
                    ),
                  ChoiceChip(
                    label: Text(l10n.plateCalcCustomBar),
                    selected: _isCustomBar,
                    onSelected: (_) {
                      setState(() {
                        _isCustomBar = true;
                        _customBarController.text =
                            WeightUnitFormatter.formatNumber(
                              _selectedBarKg,
                              widget.weightUnit,
                            );
                      });
                    },
                  ),
                ],
              ),
              if (_isCustomBar) ...<Widget>[
                const SizedBox(height: 10),
                TextField(
                  controller: _customBarController,
                  onChanged: _onCustomBarChanged,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: l10n.plateCalcCustomBarLabel,
                    filled: true,
                    fillColor: colorScheme.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // Visual Barbell representation with plates on both sides.
              SectionCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        StatusPill(
                          label: widget.weightUnit == WeightUnit.kg
                              ? l10n.plateCalcAchievable(
                                  _formatKg(result.achievableWeightKg),
                                )
                              : WeightUnitFormatter.formatWithUnit(
                                  result.achievableWeightKg,
                                  widget.weightUnit,
                                ),
                          color: colorScheme.primary,
                        ),
                        const Spacer(),
                        Text(
                          '${WeightUnitFormatter.formatWithUnit(_selectedBarKg, widget.weightUnit)} bar',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _BarbellVisual(platesPerSide: expandedPlates),
                    const SizedBox(height: 14),
                    if (result.isBelowBarWeight)
                      Text(
                        l10n.plateCalcBelowBar,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.readinessYellow,
                        ),
                        textAlign: TextAlign.center,
                      )
                    else if (result.platesPerSide.isEmpty)
                      Text(
                        l10n.plateCalcBarOnly,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      )
                    else ...<Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.plateCalcPerSideTitle,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.platesPerSide
                              .map(
                                (item) => StatusPill(
                                  label:
                                      '${item.countPerSide} × ${_formatKg(item.weightKg)} kg',
                                  color: _plateColor(item.weightKg),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ),
                    ],
                    if (!result.isExact &&
                        !result.isBelowBarWeight) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        l10n.plateCalcRemainderNote(
                          _formatKg(result.remainderKg.abs()),
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.readinessYellow,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pop(result.achievableWeightKg),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    widget.weightUnit == WeightUnit.kg
                        ? l10n.plateCalcApplyBtn(
                            _formatKg(result.achievableWeightKg),
                          )
                        : '${l10n.commonSave} (${WeightUnitFormatter.formatWithUnit(result.achievableWeightKg, widget.weightUnit)})',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _plateColor(double weightKg) {
    if (weightKg >= 25) {
      return const Color(0xFFEF4444);
    }
    if (weightKg >= 20) {
      return const Color(0xFF38BDF8);
    }
    if (weightKg >= 15) {
      return const Color(0xFFF59E0B);
    }
    if (weightKg >= 10) {
      return const Color(0xFF22C55E);
    }
    if (weightKg >= 5) {
      return const Color(0xFF2DD4BF);
    }
    if (weightKg >= 2.5) {
      return const Color(0xFF8B5CF6);
    }
    return const Color(0xFF94A3B8);
  }
}

class _BarbellVisual extends StatelessWidget {
  const _BarbellVisual({required this.platesPerSide});

  final List<double> platesPerSide;

  double _plateHeight(double weightKg) {
    if (weightKg >= 25) {
      return 68;
    }
    if (weightKg >= 20) {
      return 64;
    }
    if (weightKg >= 15) {
      return 56;
    }
    if (weightKg >= 10) {
      return 48;
    }
    if (weightKg >= 5) {
      return 40;
    }
    if (weightKg >= 2.5) {
      return 34;
    }
    return 28;
  }

  double _plateWidth(double weightKg) {
    if (weightKg >= 20) {
      return 14;
    }
    if (weightKg >= 10) {
      return 12;
    }
    return 10;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final visiblePlates = platesPerSide.take(6).toList(growable: false);
    final leftSide = visiblePlates.reversed.toList(growable: false);

    Widget buildPlate(double weightKg) {
      return Container(
        width: _plateWidth(weightKg),
        height: _plateHeight(weightKg),
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        decoration: BoxDecoration(
          color: _PlateCalculatorModalState._plateColor(weightKg),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: Colors.black.withValues(alpha: 0.25),
            width: 0.8,
          ),
        ),
      );
    }

    return SizedBox(
      height: 76,
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // Left sleeve cap
              Container(
                width: 14,
                height: 10,
                decoration: BoxDecoration(
                  color: colorScheme.outline,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(4),
                  ),
                ),
              ),
              for (final plate in leftSide) buildPlate(plate),
              // Left collar
              Container(
                width: 6,
                height: 20,
                decoration: BoxDecoration(
                  color: colorScheme.onSurfaceVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Center shaft
              Container(
                width: 84,
                height: 8,
                color: colorScheme.outlineVariant,
              ),
              // Right collar
              Container(
                width: 6,
                height: 20,
                decoration: BoxDecoration(
                  color: colorScheme.onSurfaceVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              for (final plate in visiblePlates) buildPlate(plate),
              // Right sleeve cap
              Container(
                width: 14,
                height: 10,
                decoration: BoxDecoration(
                  color: colorScheme.outline,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
