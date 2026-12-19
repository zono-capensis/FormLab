import 'package:material_ui/material_ui.dart';

import 'ecosystem_sync_service.dart';

/// Ejecuta el Deep Link a ChefIA y muestra un SnackBar con copia de prompt si no responde.
Future<ChefIaLaunchResult> launchChefIaWithFeedback(
  BuildContext context, {
  required EcosystemSyncService service,
  required int caloriesBurned,
  String? workoutType,
}) async {
  final result = await service.openChefIaPostWorkout(
    caloriesBurned: caloriesBurned,
    workoutType: workoutType,
  );

  if (!result.launched && context.mounted) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'ChefIA no está instalado. Prompt sugerido: "${result.fallbackPrompt}"',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Copiar prompt',
            onPressed: () async {
              await service.copyPromptToClipboard(result.fallbackPrompt);
              if (!context.mounted) {
                return;
              }
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Prompt post-entreno copiado al portapapeles.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            },
          ),
        ),
      );
  }

  return result;
}
