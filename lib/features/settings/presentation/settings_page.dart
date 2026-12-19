import 'package:material_ui/material_ui.dart';

import '../../../core/ai/ai_settings_repository.dart';
import '../../../core/database/database_tables.dart';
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
  });

  final ThemeController themeController;
  final AiSettingsRepository? aiSettingsRepository;
  final MobilityRepository? mobilityRepository;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final AiSettingsRepository _aiSettingsRepository;
  late final MobilityRepository _mobilityRepository;
  final TextEditingController _apiKeyController = TextEditingController();

  bool _obscureKey = true;
  bool _hasSavedKey = false;
  bool _loadingKey = true;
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
    if (!mounted) {
      return;
    }
    setState(() {
      _hasSavedKey = stored != null && stored.isNotEmpty;
      if (_hasSavedKey) {
        _apiKeyController.text = stored!;
      }
      _mobilityReminder = reminder;
      _loadingKey = false;
    });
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
          const SectionHeader(title: 'Ecosistema conectado'),
          const SizedBox(height: 10),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: Icon(
                    Icons.local_fire_department_outlined,
                    color: colorScheme.secondary,
                  ),
                  title: const Text('Macrolab'),
                  subtitle: const Text(
                    'Sincronización de gasto calórico y objetivos de entrenamiento.',
                  ),
                  trailing: StatusPill(
                    label: 'Fase 8',
                    color: colorScheme.secondary,
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: Icon(
                    Icons.restaurant_menu_outlined,
                    color: colorScheme.secondary,
                  ),
                  title: const Text('ChefIA'),
                  subtitle: const Text(
                    'Deep Links a recetas altas en proteína post-entreno.',
                  ),
                  trailing: StatusPill(
                    label: 'Fase 8',
                    color: colorScheme.secondary,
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
