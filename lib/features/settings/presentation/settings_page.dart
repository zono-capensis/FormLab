import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_tables.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/section_card.dart';

/// Pantalla de Ajustes (placeholder estructurado para ecosistema, IA y preferencias).
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.themeController,
  });

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
                  listenable: themeController,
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
                        selected: <ThemeMode>{themeController.themeMode},
                        onSelectionChanged: (selection) {
                          themeController.setThemeMode(selection.first);
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Inteligencia Artificial'),
          const SizedBox(height: 10),
          SectionCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: Icon(
                Icons.key_outlined,
                color: colorScheme.primary,
              ),
              title: const Text('Gemini API Key'),
              subtitle: const Text(
                'Configuración de clave personal para adaptación inteligente y reemplazos en vivo.',
              ),
              trailing: StatusPill(
                label: 'Fase 5',
                color: colorScheme.primary,
              ),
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
                        '(preferencias, check-ins, ejercicios, rutinas, sesiones y cardio)',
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
