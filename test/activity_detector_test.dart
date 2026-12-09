import 'package:fitness_tracker/features/activity/data/activity_detector.dart';
import 'package:fitness_tracker/features/auth/domain/entities/step_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final detector = ActivityDetector();

  test('magnitud casi constante (~9.8) => quieto', () {
    final data = List.generate(50, (i) => 9.8 + (i.isEven ? 0.05 : -0.05));
    expect(detector.classify(data), ActivityType.stationary);
  });

  test('oscilación moderada => caminando', () {
    final data = List.generate(50, (i) => 9.8 + (i.isEven ? 2.5 : -2.5));
    expect(detector.classify(data), ActivityType.walking);
  });

  test('oscilación fuerte => corriendo', () {
    final data = List.generate(50, (i) => 9.8 + (i.isEven ? 7.0 : -7.0));
    expect(detector.classify(data), ActivityType.running);
  });
}
