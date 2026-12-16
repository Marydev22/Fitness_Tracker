import 'package:fitness_tracker/features/history/domain/entities/activity_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toJson/fromJson conserva los datos del registro', () {
    final record = ActivityRecord(
      kind: ActivityKind.running,
      startedAt: DateTime(2026, 12, 15, 7, 30),
      durationMinutes: 45,
      distanceKm: 7.25,
      steps: 8200,
      calories: 435,
      notes: '  Parque  ',
    );

    final json = record.toJson();
    expect(json['activity_type'], 'running');
    expect(json['notes'], 'Parque');
    expect(json.containsKey('id'), isFalse);

    final restored = ActivityRecord.fromJson({...json, 'id': 'abc'});
    expect(restored.id, 'abc');
    expect(restored.kind, ActivityKind.running);
    expect(restored.startedAt, record.startedAt);
    expect(restored.durationMinutes, 45);
    expect(restored.distanceKm, 7.25);
    expect(restored.notes, 'Parque');
  });

  test(
    'notas vacías se guardan como null y tipos desconocidos como "other"',
    () {
      final record = ActivityRecord(
        kind: ActivityKind.gym,
        startedAt: DateTime(2026),
        durationMinutes: 30,
        notes: '   ',
      );
      expect(record.toJson()['notes'], isNull);
      expect(ActivityKind.fromDb('yoga'), ActivityKind.other);
    },
  );
}
