import 'package:material_ui/material_ui.dart';

/// Paleta técnica y deportiva de FormLab para los modos claro y oscuro.
abstract final class AppColors {
  // --- Dark Theme ---
  static const Color darkBackground = Color(0xFF0B0F14);
  static const Color darkSurface = Color(0xFF121821);
  static const Color darkSurfaceElevated = Color(0xFF1A222E);
  static const Color darkBorder = Color(0xFF243040);
  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkOnPrimary = Color(0xFF042F2E);
  static const Color darkSecondary = Color(0xFF38BDF8);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // --- Light Theme ---
  static const Color lightBackground = Color(0xFFF4F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEAF0F6);
  static const Color lightBorder = Color(0xFFD5DFEA);
  static const Color lightPrimary = Color(0xFF0D9488);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSecondary = Color(0xFF0284C7);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // --- Semáforo de Readiness y acentos semánticos ---
  static const Color readinessGreen = Color(0xFF22C55E);
  static const Color readinessYellow = Color(0xFFF59E0B);
  static const Color readinessRed = Color(0xFFEF4444);
  static const Color readinessNeutral = Color(0xFF64748B);

  static const Color cardioAccent = Color(0xFFF97316);
  static const Color mobilityAccent = Color(0xFF8B5CF6);
}

/// Extensión de tema para exponer colores semánticos específicos de FormLab.
@immutable
class FormLabColors extends ThemeExtension<FormLabColors> {
  const FormLabColors({
    required this.readinessGreen,
    required this.readinessYellow,
    required this.readinessRed,
    required this.readinessNeutral,
    required this.cardioAccent,
    required this.mobilityAccent,
    required this.cardBorder,
  });

  final Color readinessGreen;
  final Color readinessYellow;
  final Color readinessRed;
  final Color readinessNeutral;
  final Color cardioAccent;
  final Color mobilityAccent;
  final Color cardBorder;

  static const FormLabColors dark = FormLabColors(
    readinessGreen: AppColors.readinessGreen,
    readinessYellow: AppColors.readinessYellow,
    readinessRed: AppColors.readinessRed,
    readinessNeutral: AppColors.readinessNeutral,
    cardioAccent: AppColors.cardioAccent,
    mobilityAccent: AppColors.mobilityAccent,
    cardBorder: AppColors.darkBorder,
  );

  static const FormLabColors light = FormLabColors(
    readinessGreen: AppColors.readinessGreen,
    readinessYellow: AppColors.readinessYellow,
    readinessRed: AppColors.readinessRed,
    readinessNeutral: AppColors.readinessNeutral,
    cardioAccent: AppColors.cardioAccent,
    mobilityAccent: AppColors.mobilityAccent,
    cardBorder: AppColors.lightBorder,
  );

  @override
  FormLabColors copyWith({
    Color? readinessGreen,
    Color? readinessYellow,
    Color? readinessRed,
    Color? readinessNeutral,
    Color? cardioAccent,
    Color? mobilityAccent,
    Color? cardBorder,
  }) {
    return FormLabColors(
      readinessGreen: readinessGreen ?? this.readinessGreen,
      readinessYellow: readinessYellow ?? this.readinessYellow,
      readinessRed: readinessRed ?? this.readinessRed,
      readinessNeutral: readinessNeutral ?? this.readinessNeutral,
      cardioAccent: cardioAccent ?? this.cardioAccent,
      mobilityAccent: mobilityAccent ?? this.mobilityAccent,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  FormLabColors lerp(ThemeExtension<FormLabColors>? other, double t) {
    if (other is! FormLabColors) {
      return this;
    }
    return FormLabColors(
      readinessGreen: Color.lerp(readinessGreen, other.readinessGreen, t)!,
      readinessYellow: Color.lerp(readinessYellow, other.readinessYellow, t)!,
      readinessRed: Color.lerp(readinessRed, other.readinessRed, t)!,
      readinessNeutral: Color.lerp(
        readinessNeutral,
        other.readinessNeutral,
        t,
      )!,
      cardioAccent: Color.lerp(cardioAccent, other.cardioAccent, t)!,
      mobilityAccent: Color.lerp(mobilityAccent, other.mobilityAccent, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}
