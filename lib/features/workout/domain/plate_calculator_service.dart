/// Cantidad de discos de un mismo peso que van a cada lado de la barra.
class PlateAllocation {
  const PlateAllocation({
    required this.weightKg,
    required this.countPerSide,
  });

  final double weightKg;
  final int countPerSide;
}

/// Resultado del cálculo de discos estándar por lado para una carga objetivo.
class PlateCalculationResult {
  const PlateCalculationResult({
    required this.targetWeightKg,
    required this.barWeightKg,
    required this.achievableWeightKg,
    required this.remainderKg,
    required this.platesPerSide,
  });

  final double targetWeightKg;
  final double barWeightKg;
  final double achievableWeightKg;
  final double remainderKg;
  final List<PlateAllocation> platesPerSide;

  /// Lista expandida de discos ordenados de mayor a menor para render visual.
  List<double> get expandedPlatesPerSide {
    final expanded = <double>[];
    for (final allocation in platesPerSide) {
      for (var i = 0; i < allocation.countPerSide; i++) {
        expanded.add(allocation.weightKg);
      }
    }
    return List<double>.unmodifiable(expanded);
  }

  double get totalPlatesWeightKg =>
      (achievableWeightKg - barWeightKg).clamp(0, double.infinity);

  bool get isExact => remainderKg.abs() < 0.01;
  bool get isBelowBarWeight => targetWeightKg < barWeightKg;
}

/// Servicio puro en Dart para calcular discos estándar por lado de la barra.
class PlateCalculatorService {
  const PlateCalculatorService();

  static const List<double> standardBarWeightsKg = <double>[20.0, 15.0, 10.0];
  static const List<double> standardPlatesKg = <double>[
    25.0,
    20.0,
    15.0,
    10.0,
    5.0,
    2.5,
    1.25,
  ];

  /// Calcula la combinación mínima de discos estándar por lado para [targetWeightKg].
  PlateCalculationResult calculate({
    required double targetWeightKg,
    double barWeightKg = 20.0,
    List<double> availablePlatesKg = standardPlatesKg,
  }) {
    final safeBar = barWeightKg < 0 ? 0.0 : barWeightKg;
    final safeTarget = targetWeightKg < 0 ? 0.0 : targetWeightKg;

    if (safeTarget <= safeBar) {
      return PlateCalculationResult(
        targetWeightKg: safeTarget,
        barWeightKg: safeBar,
        achievableWeightKg: safeBar,
        remainderKg: safeTarget - safeBar,
        platesPerSide: const <PlateAllocation>[],
      );
    }

    final sortedPlates = List<double>.from(availablePlatesKg)
      ..sort((a, b) => b.compareTo(a));

    // Trabajamos en centésimas (enteros) para evitar errores de punto flotante
    // con discos de 1.25 kg y 2.5 kg.
    final targetPerSideCents = (((safeTarget - safeBar) / 2.0) * 100).round();
    var remainingPerSideCents = targetPerSideCents;
    final allocations = <PlateAllocation>[];

    for (final plate in sortedPlates) {
      if (plate <= 0) {
        continue;
      }
      final plateCents = (plate * 100).round();
      if (plateCents <= 0 || remainingPerSideCents < plateCents) {
        continue;
      }
      final count = remainingPerSideCents ~/ plateCents;
      if (count > 0) {
        allocations.add(
          PlateAllocation(weightKg: plate, countPerSide: count),
        );
        remainingPerSideCents -= count * plateCents;
      }
    }

    final loadedPerSideKg =
        (targetPerSideCents - remainingPerSideCents) / 100.0;
    final achievable = safeBar + loadedPerSideKg * 2.0;
    final remainder = double.parse((safeTarget - achievable).toStringAsFixed(2));

    return PlateCalculationResult(
      targetWeightKg: safeTarget,
      barWeightKg: safeBar,
      achievableWeightKg: double.parse(achievable.toStringAsFixed(2)),
      remainderKg: remainder,
      platesPerSide: List<PlateAllocation>.unmodifiable(allocations),
    );
  }
}
