/// Unidad de peso visible para el usuario.
///
/// Regla de integridad: todo almacenamiento interno en SQLite y todos los
/// contratos JSON con MacroLab permanecen estrictamente en kilogramos (`kg`).
enum WeightUnit {
  kg('kg', 'kg'),
  lb('lb', 'lb');

  const WeightUnit(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static WeightUnit fromStorage(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'lb' || normalized == 'lbs') {
      return WeightUnit.lb;
    }
    return WeightUnit.kg;
  }
}

/// Utilidad pura en Dart para convertir y formatear pesos entre `kg` (base SQLite)
/// y la unidad de visualización activa (`kg` o `lb`).
abstract final class WeightUnitFormatter {
  static const double lbPerKg = 2.2046226218;

  /// Convierte kilogramos internos a la unidad visible, redondeando limpiamente.
  static double kgToDisplay(double kg, WeightUnit unit) {
    if (unit == WeightUnit.kg) {
      return _roundToDecimals(kg, 2);
    }
    final rawLb = kg * lbPerKg;
    // Redondeo a 0.5 lb para pesos habituales de gimnasio (>= 1 lb).
    if (rawLb.abs() >= 1.0) {
      return (rawLb * 2).round() / 2.0;
    }
    return _roundToDecimals(rawLb, 1);
  }

  /// Convierte un valor introducido por el usuario en [unit] de vuelta a `kg`
  /// para persistirlo de forma consistente en SQLite.
  static double displayToKg(double displayValue, WeightUnit unit) {
    if (unit == WeightUnit.kg) {
      return _roundToDecimals(displayValue, 2);
    }
    return _roundToDecimals(displayValue / lbPerKg, 2);
  }

  /// Formatea el número sin unidad (ej. `60`, `62.5`, `135`).
  static String formatNumber(double kg, WeightUnit unit) {
    final value = kgToDisplay(kg, unit);
    return formatRawNumber(value);
  }

  /// Formatea un número ya expresado en la unidad de destino.
  static String formatRawNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    if ((value * 10) == (value * 10).roundToDouble()) {
      return value.toStringAsFixed(1);
    }
    return value.toStringAsFixed(2);
  }

  /// Formatea el peso con su etiqueta de unidad (ej. `60 kg` o `132.5 lb`).
  static String formatWithUnit(double kg, WeightUnit unit) {
    return '${formatNumber(kg, unit)} ${unit.label}';
  }

  /// Formatea volumen acumulado (ej. `12.4k kg` o `27.3k lb`).
  static String formatVolume(double volumeKg, WeightUnit unit) {
    final display = unit == WeightUnit.kg ? volumeKg : volumeKg * lbPerKg;
    if (display >= 10000) {
      return '${(display / 1000).toStringAsFixed(1)}k ${unit.label}';
    }
    return '${display.round()} ${unit.label}';
  }

  /// Formatea un eje/etiqueta compacta de gráfica (ej. `100 kg` o `220 lb`).
  static String formatAxisLabel(double kg, WeightUnit unit) {
    final display = unit == WeightUnit.kg ? kg : kg * lbPerKg;
    if (display >= 1000) {
      return '${(display / 1000).toStringAsFixed(1)}k';
    }
    return '${display.round()}';
  }

  static double _roundToDecimals(double value, int decimals) {
    final factor = switch (decimals) {
      1 => 10.0,
      2 => 100.0,
      _ => 1.0,
    };
    return (value * factor).round() / factor;
  }
}
