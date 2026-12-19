import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../data/cardio_repository.dart';
import '../domain/cardio_session.dart';

/// Módulo de registro y seguimiento de cardio y caminadora (Fase 4).
class CardioPage extends StatefulWidget {
  const CardioPage({
    super.key,
    this.cardioRepository,
  });

  final CardioRepository? cardioRepository;

  @override
  State<CardioPage> createState() => _CardioPageState();
}

class _CardioPageState extends State<CardioPage> {
  late final CardioRepository _repository;

  CardioType _selectedType = CardioType.treadmill;
  final TextEditingController _durationController =
      TextEditingController(text: '30');
  final TextEditingController _speedController =
      TextEditingController(text: '5.5');
  final TextEditingController _inclineController =
      TextEditingController(text: '4.0');
  final TextEditingController _distanceController = TextEditingController();
  final TextEditingController _stepsController = TextEditingController();
  final TextEditingController _caloriesController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  bool _caloriesManuallyEdited = false;
  bool _isSaving = false;
  bool _isLoadingHistory = true;
  List<CardioSession> _recentSessions = const <CardioSession>[];

  @override
  void initState() {
    super.initState();
    _repository = widget.cardioRepository ?? CardioRepository();
    _recalculateCalories();
    _loadHistory();
  }

  @override
  void dispose() {
    _durationController.dispose();
    _speedController.dispose();
    _inclineController.dispose();
    _distanceController.dispose();
    _stepsController.dispose();
    _caloriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final sessions = await _repository.getRecentCardioSessions();
    if (!mounted) {
      return;
    }
    setState(() {
      _recentSessions = sessions;
      _isLoadingHistory = false;
    });
  }

  double? _parseDouble(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  int? _parseInt(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return int.tryParse(trimmed);
  }

  void _recalculateCalories({bool force = false}) {
    if (_caloriesManuallyEdited && !force) {
      return;
    }
    final duration = _parseInt(_durationController.text) ?? 0;
    final speed = _parseDouble(_speedController.text);
    final incline = _parseDouble(_inclineController.text);
    final estimated = CardioCalorieEstimator.estimate(
      type: _selectedType,
      durationMinutes: duration,
      speedKmh: speed,
      inclinePercent: incline,
    );
    _caloriesController.text = '$estimated';
    if (force) {
      setState(() => _caloriesManuallyEdited = false);
    }
  }

  Future<void> _saveCardio() async {
    if (_isSaving) {
      return;
    }
    final duration = _parseInt(_durationController.text) ?? 0;
    if (duration <= 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Ingresa una duración válida en minutos.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    setState(() => _isSaving = true);

    final speed = _parseDouble(_speedController.text);
    final incline = _parseDouble(_inclineController.text);
    var distance = _parseDouble(_distanceController.text);
    if (distance == null && speed != null && speed > 0) {
      distance = double.parse((speed * (duration / 60.0)).toStringAsFixed(2));
    }
    final steps = _parseInt(_stepsController.text);
    final calories = _parseInt(_caloriesController.text) ??
        CardioCalorieEstimator.estimate(
          type: _selectedType,
          durationMinutes: duration,
          speedKmh: speed,
          inclinePercent: incline,
        );

    final session = CardioSession(
      type: _selectedType,
      durationMinutes: duration,
      inclinePercent: incline,
      speedKmh: speed,
      distanceKm: distance,
      steps: steps,
      estimatedCalories: calories,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: DateTime.now(),
    );

    await _repository.saveCardioSession(session);
    _notesController.clear();
    _distanceController.clear();
    _stepsController.clear();
    _caloriesManuallyEdited = false;
    _recalculateCalories(force: true);

    await _loadHistory();
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Sesión de ${_selectedType.label} guardada ($calories kcal est.).',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _deleteSession(CardioSession session) async {
    final id = session.id;
    if (id == null) {
      return;
    }
    await _repository.deleteCardioSession(id);
    await _loadHistory();
  }

  static IconData _iconForType(CardioType type) {
    return switch (type) {
      CardioType.treadmill => Icons.directions_run_rounded,
      CardioType.walk => Icons.directions_walk_rounded,
      CardioType.bike => Icons.directions_bike_rounded,
      CardioType.elliptical => Icons.sports_score_rounded,
      CardioType.other => Icons.favorite_outline_rounded,
    };
  }

  static String _formatShortDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cardio y caminadora'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.directions_run_rounded,
                      color: colors.cardioAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Registrar sesión de cardio',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CardioType.values
                      .map(
                        (type) => ChoiceChip(
                          label: Text(type.label),
                          selected: _selectedType == type,
                          onSelected: (_) {
                            setState(() => _selectedType = type);
                            _recalculateCalories();
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _recalculateCalories(),
                  decoration: const InputDecoration(
                    labelText: 'Duración (minutos)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: const <int>[15, 20, 30, 45, 60]
                      .map(
                        (min) => ActionChip(
                          label: Text('$min min'),
                          onPressed: () {
                            _durationController.text = '$min';
                            _recalculateCalories();
                            setState(() {});
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _speedController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => _recalculateCalories(),
                        decoration: const InputDecoration(
                          labelText: 'Velocidad (km/h)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _inclineController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => _recalculateCalories(),
                        decoration: const InputDecoration(
                          labelText: 'Inclinación (%)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _distanceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Distancia (km, opc.)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _stepsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Pasos (opc.)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _caloriesController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) {
                          if (!_caloriesManuallyEdited) {
                            setState(() => _caloriesManuallyEdited = true);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Calorías estimadas (kcal)',
                          helperText: _caloriesManuallyEdited
                              ? 'Editado manualmente'
                              : 'Estimado automático por fórmula MET',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_caloriesManuallyEdited) ...<Widget>[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => _recalculateCalories(force: true),
                        child: const Text('Recalcular'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notas (opcional)',
                    hintText: 'Ej. Zona 2 post-pierna',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _saveCardio,
                    icon: const Icon(Icons.local_fire_department_outlined),
                    label: const Text('Guardar sesión de cardio'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Sesiones recientes',
            trailing: _recentSessions.isNotEmpty
                ? StatusPill(
                    label: '${_recentSessions.length}',
                    color: colors.cardioAccent,
                  )
                : null,
          ),
          const SizedBox(height: 10),
          if (_isLoadingHistory)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_recentSessions.isEmpty)
            SectionCard(
              child: Text(
                'Aún no hay sesiones de cardio registradas. Guarda tu primera '
                'caminata o sesión de caminadora arriba.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            )
          else
            Column(
              children: <Widget>[
                for (var i = 0; i < _recentSessions.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  _CardioHistoryCard(
                    session: _recentSessions[i],
                    icon: _iconForType(_recentSessions[i].type),
                    accentColor: colors.cardioAccent,
                    dateLabel: _formatShortDate(_recentSessions[i].createdAt),
                    onDelete: () => _deleteSession(_recentSessions[i]),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _CardioHistoryCard extends StatelessWidget {
  const _CardioHistoryCard({
    required this.session,
    required this.icon,
    required this.accentColor,
    required this.dateLabel,
    required this.onDelete,
  });

  final CardioSession session;
  final IconData icon;
  final Color accentColor;
  final String dateLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      session.type.label,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dateLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    StatusPill(
                      label: '${session.durationMinutes} min',
                      color: colorScheme.primary,
                    ),
                    StatusPill(
                      label: '${session.estimatedCalories} kcal',
                      color: accentColor,
                      icon: Icons.local_fire_department_outlined,
                    ),
                    if (session.speedKmh != null)
                      StatusPill(
                        label: '${session.speedKmh!.toStringAsFixed(1)} km/h',
                        color: colorScheme.secondary,
                      ),
                    if (session.inclinePercent != null &&
                        session.inclinePercent! > 0)
                      StatusPill(
                        label: '${session.inclinePercent!.toStringAsFixed(1)}% incl.',
                        color: colorScheme.secondary,
                      ),
                    if (session.distanceKm != null)
                      StatusPill(
                        label: '${session.distanceKm!.toStringAsFixed(2)} km',
                        color: colorScheme.secondary,
                      ),
                    if (session.steps != null)
                      StatusPill(
                        label: '${session.steps} pasos',
                        color: colorScheme.secondary,
                      ),
                  ],
                ),
                if (session.notes != null && session.notes!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    session.notes!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Eliminar sesión',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
