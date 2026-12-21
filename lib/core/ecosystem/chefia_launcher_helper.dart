import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extensions.dart';
import 'ecosystem_sync_service.dart';

/// Ejecuta el Deep Link a ChefIA y muestra un SnackBar con copia de prompt si no responde.
Future<ChefIaLaunchResult> launchChefIaWithFeedback(
  BuildContext context, {
  required EcosystemSyncService service,
  required int caloriesBurned,
  String? workoutType,
}) async {
  final l10n = context.l10n;
  final safeKcal = caloriesBurned > 0 ? caloriesBurned : 350;
  final localizedPrompt = l10n.chefIaFallbackPromptTemplate(safeKcal);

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
          content: Text(l10n.chefIaNotInstalled(localizedPrompt)),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: l10n.chefIaCopyPrompt,
            onPressed: () async {
              await service.copyPromptToClipboard(localizedPrompt);
              if (!context.mounted) {
                return;
              }
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(l10n.chefIaPromptCopied),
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
