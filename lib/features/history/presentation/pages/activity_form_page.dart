import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/activity_repository.dart';
import '../../domain/entities/activity_record.dart';

/// Formulario para CREAR o EDITAR un registro del historial.
///
/// - Sin [initial] o con [initial] sin id: crea un registro nuevo
///   (por ejemplo, prellenado con los datos de una ruta GPS).
/// - Con [initial] con id: edita ese registro.
///
/// Devuelve `true` con Navigator.pop si se guardó.
class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({super.key, required this.repository, this.initial});

  final ActivityRepository repository;
  final ActivityRecord? initial;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _formKey = GlobalKey<FormState>();
  late ActivityKind _kind;
  late DateTime _startedAt;
  late final TextEditingController _duration;
  late final TextEditingController _distance;
  late final TextEditingController _steps;
  late final TextEditingController _calories;
  late final TextEditingController _notes;
  bool _saving = false;

  bool get _isEditing => widget.initial?.id != null;

  @override
  void initState() {
    super.initState();
    final r = widget.initial;
    _kind = r?.kind ?? ActivityKind.walking;
    _startedAt = r?.startedAt ?? DateTime.now();
    _duration = TextEditingController(text: r?.durationMinutes.toString());
    _distance = TextEditingController(text: _fmt(r?.distanceKm, 2));
    _steps = TextEditingController(text: r?.steps.toString());
    _calories = TextEditingController(text: _fmt(r?.calories, 1));
    _notes = TextEditingController(text: r?.notes);
  }

  static String? _fmt(double? v, int decimals) =>
      v?.toStringAsFixed(decimals);

  @override
  void dispose() {
    for (final c in [_duration, _distance, _steps, _calories, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startedAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startedAt),
    );
    if (time == null) return;

    setState(() {
      _startedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final record = ActivityRecord(
      id: widget.initial?.id,
      kind: _kind,
      startedAt: _startedAt,
      durationMinutes: int.parse(_duration.text.trim()),
      distanceKm: _parseDouble(_distance.text),
      steps: int.tryParse(_steps.text.trim()) ?? 0,
      calories: _parseDouble(_calories.text),
      notes: _notes.text,
    );

    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await widget.repository.update(record);
      } else {
        await widget.repository.create(record);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  static double _parseDouble(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.')) ?? 0;

  String? _validatePositiveInt(String? value) {
    final n = int.tryParse(value?.trim() ?? '');
    if (n == null || n <= 0) return 'Ingresa un número entero mayor que 0';
    return null;
  }

  String? _validateOptionalInt(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final n = int.tryParse(value.trim());
    if (n == null || n < 0) return 'Ingresa un número entero válido';
    return null;
  }

  String? _validateOptionalDouble(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final n = double.tryParse(value.trim().replaceAll(',', '.'));
    if (n == null || n < 0) return 'Ingresa un número válido';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final dateLabel =
        '${localizations.formatMediumDate(_startedAt)}  '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(_startedAt))}';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar actividad' : 'Nueva actividad'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<ActivityKind>(
              initialValue: _kind,
              decoration: const InputDecoration(
                labelText: 'Tipo de actividad',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final kind in ActivityKind.values)
                  DropdownMenuItem(value: kind, child: Text(kind.label)),
              ],
              onChanged: (kind) => setState(() => _kind = kind ?? _kind),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Fecha y hora de inicio'),
              subtitle: Text(dateLabel),
              trailing: const Icon(Icons.edit_calendar),
              onTap: _pickDateTime,
            ),
            const SizedBox(height: 8),
            _numberField(
              controller: _duration,
              label: 'Duración (minutos)',
              icon: Icons.timer,
              validator: _validatePositiveInt,
            ),
            _numberField(
              controller: _distance,
              label: 'Distancia (km)',
              icon: Icons.straighten,
              decimal: true,
              validator: _validateOptionalDouble,
            ),
            _numberField(
              controller: _steps,
              label: 'Pasos',
              icon: Icons.directions_walk,
              validator: _validateOptionalInt,
            ),
            _numberField(
              controller: _calories,
              label: 'Calorías',
              icon: Icons.local_fire_department,
              decimal: true,
              validator: _validateOptionalDouble,
            ),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Notas (opcional)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isEditing ? 'Guardar cambios' : 'Registrar'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required FormFieldValidator<String> validator,
    bool decimal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
          ),
        ],
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        validator: validator,
      ),
    );
  }
}
