import 'package:equatable/equatable.dart';

/// Tipos de actividad que se pueden registrar en el historial.
/// [dbValue] es el texto guardado en la columna `activity_type`.
enum ActivityKind {
  walking('walking', 'Caminata'),
  running('running', 'Carrera'),
  cycling('cycling', 'Ciclismo'),
  gym('gym', 'Gimnasio'),
  other('other', 'Otra');

  const ActivityKind(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ActivityKind fromDb(String value) => ActivityKind.values.firstWhere(
    (k) => k.dbValue == value,
    orElse: () => ActivityKind.other,
  );
}

/// Un registro del historial de actividad física (tabla `activity_records`).
class ActivityRecord extends Equatable {
  const ActivityRecord({
    this.id,
    required this.kind,
    required this.startedAt,
    required this.durationMinutes,
    this.distanceKm = 0,
    this.steps = 0,
    this.calories = 0,
    this.notes,
  });

  /// null mientras el registro no se ha guardado (Supabase genera el uuid).
  final String? id;
  final ActivityKind kind;
  final DateTime startedAt;
  final int durationMinutes;
  final double distanceKm;
  final int steps;
  final double calories;
  final String? notes;

  factory ActivityRecord.fromJson(Map<String, dynamic> json) {
    return ActivityRecord(
      id: json['id'] as String?,
      kind: ActivityKind.fromDb(json['activity_type'] as String),
      startedAt: DateTime.parse(json['started_at'] as String).toLocal(),
      durationMinutes: json['duration_minutes'] as int,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0,
      steps: json['steps'] as int? ?? 0,
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      notes: json['notes'] as String?,
    );
  }

  /// Columnas a insertar/actualizar. No incluye `id` ni `created_at`,
  /// que los asigna la base de datos.
  Map<String, dynamic> toJson() {
    return {
      'activity_type': kind.dbValue,
      'started_at': startedAt.toUtc().toIso8601String(),
      'duration_minutes': durationMinutes,
      'distance_km': distanceKm,
      'steps': steps,
      'calories': calories,
      'notes': (notes == null || notes!.trim().isEmpty) ? null : notes!.trim(),
    };
  }

  @override
  List<Object?> get props => [
    id,
    kind,
    startedAt,
    durationMinutes,
    distanceKm,
    steps,
    calories,
    notes,
  ];
}
