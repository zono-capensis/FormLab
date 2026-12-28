import 'package:flutter/foundation.dart';

/// Registra fallos en modo debug con un resumen conciso del stack trace
/// para diagnosticar errores de red, permisos o SQLite sin ruido excesivo.
void logAppError(String scope, Object error, StackTrace stackTrace) {
  if (!kDebugMode) {
    return;
  }
  final traceLines = stackTrace.toString().split('\n');
  final snippet = traceLines.take(3).join('\n');
  debugPrint('[FormLab][$scope] $error\n$snippet');
}
