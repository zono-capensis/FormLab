import 'package:material_ui/material_ui.dart';

import '../../../core/ai/ai_settings_repository.dart';
import '../../../core/database/database_tables.dart';
import '../../../core/ecosystem/chefia_launcher_helper.dart';
import '../../../core/ecosystem/ecosystem_sync_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/section_card.dart';
import '../../mobility/data/mobility_repository.dart';

/// Pantalla de Ajustes: Tema, Gemini API Key (BYOK), Recordatorio, Ecosistema y SQLite local.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.themeController,
    this.aiSettingsRepository,
    this.mobilityRepository,
    this.ecosystemService,
  });

  final ThemeController themeController;
  final AiSettingsRepository? aiSettingsRepository;
  final MobilityRepository? mobilityRepository;
  final EcosystemSyncService? ecosystemService;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final AiSettingsRepository _aiSettingsRepository;
  late final MobilityRepository _mobilityRepository;
  late final EcosystemSyncService _ecosystemService;
  final TextEditingController _apiKeyController = TextEditingController();

  bool _obscureKey = true;
  bool _hasSavedKey = false;
  bool _loadingKey = true;
  bool _healthConnectEnabled = false;
  MobilityReminderConfig _mobilityReminder = const MobilityReminderConfig(
    enabled: false,
    hour: 16,
    minute: 0,
  );

  @override
  void initState() {
    super.initState();
    _aiSettingsRepository =
        widget.aiSettingsRepository ?? AiSettingsRepository();
    _mobilityRepository = widget.mobilityRepository ?? MobilityRepository();
    _ecosystemService = widget.ecosystemService ?? EcosystemSyncService();
    _loadSettings();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final stored = await _aiSettingsRepository.getGeminiApiKey();
    final reminder = await _mobilityRepository.getReminderConfig();
    final healthConnect = await _ecosystemService.isHealthConnectEnabled();
    if (!mounted) {
      return;
    }
    setState(() {
      _hasSavedKey = stored != null && stored.isNotEmpty;
      if (_hasSavedKey) {
        _apiKeyController.text = stored!;
      }
      _mobilityReminder = reminder;
      _healthConnectEnabled = healthConnect;
      _loadingKey = false;
    });
  }

  Future<void> _toggleHealthConnect(bool enabled) async {
    setState(() => _healthConnectEnabled = enabled);
    await _ecosystemService.setHealthConnectEnabled(enabled);
  }

  Future<void> _exportTodayJsonForMacrolab() async {
    final export = await _ecosystemService.buildDailyExport();
    if (!mounted) {
      return;
    }
    final prettyJson = export.toPrettyJson();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: const Text('Resumen de hoy (Macrolab)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'JSON estructurado listo para importar o compartir con Macrolab:',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    prettyJson,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cerrar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await _ecosystemService.copyExportToClipboard(export);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Resumen JSON de hoy copiado al portapapeles.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Copiar JSON'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _launchChefIaPreview() async {
    final export = await _ecosystemService.buildDailyExport();
    if (!mounted) {
      return;
    }
    await launchChefIaWithFeedback(
      context,
      service: _ecosystemService,
      caloriesBurned: export.caloriasEstimadas > 0
          ? export.caloriasEstimadas
          : 350,
      workoutType: export.tipoEntreno,
    );
  }

  Future<void> _toggleMobilityReminder(bool enabled) async {
    final updated = _mobilityReminder.copyWith(enabled: enabled);
    setState(() => _mobilityReminder = updated);
    await _mobilityRepository.saveReminderConfig(updated);
  }

  Future<void> _pickMobilityReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _mobilityReminder.hour,
        minute: _mobilityReminder.minute,
      ),
    );
    if (picked == null || !mounted) {
      return;
    }
    final updated = _mobilityReminder.copyWith(
      enabled: true,
      hour: picked.hour,
      minute: picked.minute,
    );
    setState(() => _mobilityReminder = updated);
    await _mobilityRepository.saveReminderConfig(updated);
  }

  Future<void> _saveApiKey() async {
    final raw = _apiKeyController.text.trim();
    if (raw.isEmpty) {
      await _clearApiKey();
      return;
    }
    await _aiSettingsRepository.saveGeminiApiKey(raw);
    if (!mounted) {
      return;
    }
    setState(() => _hasSavedKey = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('API Key de Gemini guardada localmente en este dispositivo.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _clearApiKey() async {
    await _aiSettingsRepository.clearGeminiApiKey();
    _apiKeyController.clear();
    if (!mounted) {
      return;
    }
    setState(() => _hasSavedKey = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('API Key eliminada. Coach IA funcionará en modo offline.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          const SectionHeader(title: 'Apariencia'),
          const SizedBox(height: 10),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Tema de la aplicación',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Guardado localmente en user_preferences (SQLite).',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                ListenableBuilder(
                  listenable: widget.themeController,
                  builder: (context, _) {
                    return SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const <ButtonSegment<ThemeMode>>[
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_outlined, size: 18),
                            label: Text('Sistema'),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined, size: 18),
                            label: Text('Claro'),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined, size: 18),
                            label: Text('Oscuro'),
                          ),
                        ],
                        selected: <ThemeMode>{widget.themeController.themeMode},
                        onSelectionChanged: (selection) {
                          widget.themeController.setThemeMode(selection.first);
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Inteligencia Artificial (BYOK)'),
          const SizedBox(height: 10),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.key_outlined,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Gemini API Key',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (!_loadingKey)
                      StatusPill(
                        label: _hasSavedKey ? 'Configurada' : 'Modo offline',
                        color: _hasSavedKey
                            ? colors.readinessGreen
                            : colorScheme.secondary,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Opcional (Bring Your Own Key). Se guarda únicamente en tu '
                  'dispositivo para el botón "Preguntar al Coach IA". Sin clave, '
                  'FormLab usa su motor de adaptación 100% offline.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _apiKeyController,
                  obscureText: _obscureKey,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: 'Tu API Key de Google AI Studio',
                    hintText: 'AIza...',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: IconButton(
                      tooltip: _obscureKey ? 'Mostrar clave' : 'Ocultar clave',
                      onPressed: () {
                        setState(() => _obscureKey = !_obscureKey);
                      },
                      icon: Icon(
                        _obscureKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saveApiKey,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Guardar clave'),
                      ),
                    ),
                    if (_hasSavedKey) ...<Widget>[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _clearApiKey,
                        child: const Text('Eliminar'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Recordatorio de movilidad'),
          const SizedBox(height: 10),
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.self_improvement_rounded,
                  color: colors.mobilityAccent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _pickMobilityReminderTime,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Pausa postural diaria',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          _mobilityReminder.enabled
                              ? 'Preferencia activa: ${_mobilityReminder.formattedTime}'
                              : 'Desactivado · hora sugerida ${_mobilityReminder.formattedTime}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Switch(
                  value: _mobilityReminder.enabled,
                  onChanged: _toggleMobilityReminder,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Ecosistema (Macrolab & ChefIA)'),
          const SizedBox(height: 10),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.health_and_safety_outlined,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Preparación Health Connect',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            _healthConnectEnabled
                                ? 'Adaptador listo (minSdk 26) · sincronización preparada'
                                : 'Interfaz lista para vincular gasto calórico en Android',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _healthConnectEnabled,
                      onChanged: _toggleHealthConnect,
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.local_fire_department_outlined,
                      color: colorScheme.secondary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Macrolab',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            'Exporta fecha, duración, volumen, calorías y readiness en JSON.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _exportTodayJsonForMacrolab,
                    icon: const Icon(Icons.data_object_rounded, size: 18),
                    label: const Text('Exportar resumen de hoy (JSON)'),
                  ),
                ),
                const Divider(height: 24),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.restaurant_menu_outlined,
                      color: colorScheme.secondary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'ChefIA',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            'Deep Link post-entreno (chefia://recipes) con copia de prompt de respaldo.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _launchChefIaPreview,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Buscar comida post-entreno en ChefIA'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Almacenamiento local'),
          const SizedBox(height: 10),
          SectionCard(
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.storage_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'SQLite Offline-First',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Base ${DatabaseTables.databaseName} · esquema v${DatabaseTables.databaseVersion} '
                        '(preferencias, check-ins, ejercicios, rutinas, sesiones, cardio y movilidad)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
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
    );
  }
}
