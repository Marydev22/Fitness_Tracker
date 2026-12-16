import 'package:material_ui/material_ui.dart';

import '../../data/activity_repository.dart';
import '../../domain/entities/activity_record.dart';
import 'activity_form_page.dart';

/// Historial de actividad física guardado en Supabase.
///
/// CRUD:
/// - Read:   al abrir y al deslizar hacia abajo (pull to refresh).
/// - Create: botón "+".
/// - Update: tocar un registro.
/// - Delete: deslizar un registro hacia la izquierda.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.repository});

  final ActivityRepository repository;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<ActivityRecord> _records = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final records = await widget.repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _openForm([ActivityRecord? record]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ActivityFormPage(repository: widget.repository, initial: record),
      ),
    );
    if (saved == true) await _load();
  }

  Future<bool> _confirmDelete(ActivityRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar actividad'),
        content: Text(
          '¿Eliminar "${record.kind.label}" del '
          '${MaterialLocalizations.of(context).formatMediumDate(record.startedAt)}? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete(ActivityRecord record) async {
    final index = _records.indexOf(record);
    setState(() => _records.remove(record));
    try {
      await widget.repository.delete(record.id!);
    } catch (e) {
      if (!mounted) return;
      // Revertir si Supabase rechazó el borrado.
      setState(() => _records.insert(index, record));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de actividad'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        tooltip: 'Registrar actividad',
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading && _records.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _MessageView(
        icon: Icons.cloud_off,
        title: 'No se pudo cargar el historial',
        message: _error!,
        action: OutlinedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: const Text('Reintentar'),
        ),
      );
    }

    if (_records.isEmpty) {
      return const _MessageView(
        icon: Icons.fitness_center,
        title: 'Aún no hay actividades',
        message: 'Pulsa + para registrar tu primera actividad.',
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _records.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return _Summary(records: _records);
        final record = _records[i - 1];
        return Dismissible(
          key: ValueKey(record.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDelete(record),
          onDismissed: (_) => _delete(record),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          child: _RecordTile(record: record, onTap: () => _openForm(record)),
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.records});

  final List<ActivityRecord> records;

  @override
  Widget build(BuildContext context) {
    final km = records.fold<double>(0, (sum, r) => sum + r.distanceKm);
    final minutes = records.fold<int>(0, (sum, r) => sum + r.durationMinutes);
    final calories = records.fold<double>(0, (sum, r) => sum + r.calories);

    Widget metric(String value, String label) => Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          metric('${records.length}', 'actividades'),
          metric(km.toStringAsFixed(1), 'km'),
          metric('$minutes', 'minutos'),
          metric(calories.toStringAsFixed(0), 'cal'),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record, required this.onTap});

  final ActivityRecord record;
  final VoidCallback onTap;

  static const _icons = {
    ActivityKind.walking: Icons.directions_walk,
    ActivityKind.running: Icons.directions_run,
    ActivityKind.cycling: Icons.directions_bike,
    ActivityKind.gym: Icons.fitness_center,
    ActivityKind.other: Icons.sports,
  };

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    final date =
        '${loc.formatMediumDate(record.startedAt)} · '
        '${loc.formatTimeOfDay(TimeOfDay.fromDateTime(record.startedAt))}';

    final details = [
      '${record.durationMinutes} min',
      if (record.distanceKm > 0) '${record.distanceKm.toStringAsFixed(2)} km',
      if (record.steps > 0) '${record.steps} pasos',
      if (record.calories > 0) '${record.calories.toStringAsFixed(0)} cal',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF6366F1).withValues(alpha: 0.12),
          foregroundColor: const Color(0xFF6366F1),
          child: Icon(_icons[record.kind]),
        ),
        title: Text(
          record.kind.label,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          [date, details, if (record.notes != null) record.notes!].join('\n'),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // ListView para que el pull to refresh funcione también aquí.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(icon, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey[700]),
        ),
        if (action != null) ...[
          const SizedBox(height: 16),
          Center(child: action!),
        ],
      ],
    );
  }
}
