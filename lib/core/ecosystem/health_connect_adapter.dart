/// Contrato preparado para futura sincronización con Android Health Connect.
///
/// FormLab ya está configurado con `minSdk = 26` (requisito base de Health
/// Connect). Esta interfaz permite conectar el plugin oficial sin alterar la
/// capa de presentación ni forzar permisos nativos en compilaciones previas.
abstract interface class HealthConnectAdapter {
  /// Indica si el adaptador nativo está disponible en este compilado.
  Future<bool> isAvailable();

  /// Sincroniza el gasto calórico y minutos activos hacia Health Connect.
  Future<bool> writeWorkoutCalories({
    required DateTime start,
    required DateTime end,
    required int calories,
    required String workoutLabel,
  });
}

/// Implementación segura por defecto mientras Health Connect no esté vinculado.
class StubHealthConnectAdapter implements HealthConnectAdapter {
  const StubHealthConnectAdapter();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> writeWorkoutCalories({
    required DateTime start,
    required DateTime end,
    required int calories,
    required String workoutLabel,
  }) async {
    return false;
  }
}
