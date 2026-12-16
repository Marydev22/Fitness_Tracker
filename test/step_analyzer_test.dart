import 'dart:async';

import 'package:fitness_tracker/features/auth/data/datasources/accelerometer_datasource.dart';
import 'package:fitness_tracker/features/auth/domain/entities/step_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  group('StepAnalyzer', () {
    test('emite datos solo cada 3 muestras', () {
      final analyzer = StepAnalyzer();
      expect(analyzer.addSample(0, 0, 9.8), isNull);
      expect(analyzer.addSample(0, 0, 9.8), isNull);
      expect(analyzer.addSample(0, 0, 9.8), isNotNull);
    });

    test('cuenta un paso por cada cruce hacia arriba del umbral', () {
      final analyzer = StepAnalyzer();
      for (var i = 0; i < 5; i++) {
        analyzer.addSample(0, 0, 9.8); // por debajo
        analyzer.addSample(0, 0, 14); // cruza el umbral: paso
        analyzer.addSample(0, 0, 14.5); // sigue arriba: no cuenta
      }
      expect(analyzer.stepCount, 5);
    });

    test('magnitud constante alta => corriendo tras confirmar', () {
      final analyzer = StepAnalyzer();
      StepData? last;
      for (var i = 0; i < 30; i++) {
        last = analyzer.addSample(0, 0, 15) ?? last;
      }
      expect(last!.activityType, ActivityType.running);
    });

    test('reset pone el contador a cero', () {
      final analyzer = StepAnalyzer()
        ..addSample(0, 0, 9.8)
        ..addSample(0, 0, 14);
      expect(analyzer.stepCount, 1);
      analyzer.reset();
      expect(analyzer.stepCount, 0);
    });
  });

  test(
    'el datasource transforma el stream de sensors_plus en StepData',
    () async {
      final controller = StreamController<AccelerometerEvent>();
      final dataSource = AccelerometerDataSourceImpl(
        accelerometer: () => controller.stream,
      );
      final results = <StepData>[];
      final sub = dataSource.stepStream.listen(results.add);

      final now = DateTime.now();
      for (final z in [9.8, 14.0, 9.8, 14.0, 9.8, 14.0]) {
        controller.add(AccelerometerEvent(0, 0, z, now));
      }
      await Future<void>.delayed(Duration.zero);

      expect(results, hasLength(2));
      expect(results.last.stepCount, 3);
      await sub.cancel();
      await controller.close();
    },
  );
}
