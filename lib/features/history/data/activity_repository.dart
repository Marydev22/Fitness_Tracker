import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/entities/activity_record.dart';

/// CRUD del historial de actividad física.
abstract class ActivityRepository {
  Future<List<ActivityRecord>> fetchAll();
  Future<ActivityRecord> create(ActivityRecord record);
  Future<ActivityRecord> update(ActivityRecord record);
  Future<void> delete(String id);
}

/// Implementación con Supabase (BaaS). Cada método se traduce en una
/// petición a la API REST (PostgREST) de la tabla `activity_records`.
class SupabaseActivityRepository implements ActivityRepository {
  SupabaseActivityRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  static const _table = 'activity_records';

  final SupabaseClient _client;

  /// READ: todos los registros, del más reciente al más antiguo.
  @override
  Future<List<ActivityRecord>> fetchAll() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('started_at', ascending: false);
    return rows.map(ActivityRecord.fromJson).toList();
  }

  /// CREATE: inserta y devuelve la fila creada (con su id).
  @override
  Future<ActivityRecord> create(ActivityRecord record) async {
    final row = await _client
        .from(_table)
        .insert(record.toJson())
        .select()
        .single();
    return ActivityRecord.fromJson(row);
  }

  /// UPDATE: modifica la fila con el mismo id.
  @override
  Future<ActivityRecord> update(ActivityRecord record) async {
    final id = record.id;
    if (id == null) {
      throw ArgumentError('No se puede actualizar un registro sin id');
    }
    final row = await _client
        .from(_table)
        .update(record.toJson())
        .eq('id', id)
        .select()
        .single();
    return ActivityRecord.fromJson(row);
  }

  /// DELETE: elimina la fila con ese id.
  @override
  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
