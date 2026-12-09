import 'package:fitness_tracker/features/fall/data/fall_detector.dart';
import 'package:fitness_tracker/features/fall/presentation/widgets/fall_alert_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Alimenta al detector con muestras a 50 Hz desde [t0].
/// Devuelve el instante final.
DateTime feed(FallDetector d, DateTime t0, Duration length,
    double Function(int i) magnitude) {
  final n = length.inMilliseconds ~/ 20;
  for (var i = 0; i < n; i++) {
    d.processSample(t0.add(Duration(milliseconds: i * 20)), magnitude(i));
  }
  return t0.add(length);
}

void main() {
  final t0 = DateTime(2026, 1, 1);

  test('impacto seguido de inmovilidad => caída', () async {
    final d = FallDetector();
    var falls = 0;
    d.onFall.listen((_) => falls++);

    d.processSample(t0, 35); // impacto
    feed(d, t0.add(const Duration(milliseconds: 20)),
        const Duration(seconds: 2), (_) => 9.8);
    await Future<void>.delayed(Duration.zero);

    expect(falls, 1);
  });

  test('impacto pero el usuario sigue moviéndose => no es caída', () async {
    final d = FallDetector();
    var falls = 0;
    d.onFall.listen((_) => falls++);

    d.processSample(t0, 35);
    feed(d, t0.add(const Duration(milliseconds: 20)),
        const Duration(seconds: 2), (i) => 9.8 + (i.isEven ? 4 : -4));
    await Future<void>.delayed(Duration.zero);

    expect(falls, 0);
  });

  test('correr (picos de ~20) no supera el umbral de impacto', () async {
    final d = FallDetector();
    var falls = 0;
    d.onFall.listen((_) => falls++);

    feed(d, t0, const Duration(seconds: 5), (i) => i % 10 == 0 ? 20 : 9.8);
    await Future<void>.delayed(Duration.zero);

    expect(falls, 0);
  });

  test('cooldown evita alertas duplicadas', () async {
    final d = FallDetector();
    var falls = 0;
    d.onFall.listen((_) => falls++);

    var t = t0;
    for (var k = 0; k < 2; k++) {
      d.processSample(t, 35);
      t = feed(d, t.add(const Duration(milliseconds: 20)),
          const Duration(seconds: 2), (_) => 9.8);
    }
    await Future<void>.delayed(Duration.zero);

    expect(falls, 1);
  });

  testWidgets('el diálogo muestra el mensaje reforzado a los 15 s',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: FallAlertDialog()),
    ));

    expect(find.text('¿Estás bien?'), findsOneWidget);
    expect(find.textContaining('No hemos recibido tu respuesta'), findsNothing);

    await tester.pump(const Duration(seconds: 14));
    expect(find.textContaining('No hemos recibido tu respuesta'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('No hemos recibido tu respuesta'),
        findsOneWidget);
  });
}
