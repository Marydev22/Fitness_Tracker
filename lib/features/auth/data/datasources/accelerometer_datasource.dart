import 'dart:collection';
import 'dart:math' as math;

import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../domain/entities/step_data.dart';

/// DataSource para el contador de pasos usando el plugin `sensors_plus`.
///
/// - Antes: EventChannel + SensorManager en MainActivity, y el algoritmo de
///   pasos estaba escrito en Kotlin.
/// - Ahora: sensors_plus entrega las lecturas crudas del acelerómetro como un
///   Stream de Dart y el algoritmo vive en [StepAnalyzer] (Dart puro, sin
///   código nativo propio y fácil de probar).
abstract class AccelerometerDataSource {
  Stream<StepData> get stepStream;
  Future<void> startCounting();
  Future<void> stopCounting();
  Future<bool> requestPermissions();
}

class AccelerometerDataSourceImpl implements AccelerometerDataSource {
  /// [accelerometer] permite inyectar un stream falso en los tests.
  AccelerometerDataSourceImpl({
    Stream<AccelerometerEvent> Function()? accelerometer,
  }) : _accelerometer =
           accelerometer ??
           (() => accelerometerEventStream(
             samplingPeriod: SensorInterval.gameInterval, // ~50 Hz
           ));

  final Stream<AccelerometerEvent> Function() _accelerometer;
  final StepAnalyzer _analyzer = StepAnalyzer();

  /// El sensor se activa al suscribirse y se libera al cancelar la
  /// suscripción (lo que antes hacían onListen/onCancel en Kotlin).
  @override
  Stream<StepData> get stepStream => _accelerometer()
      .map((e) => _analyzer.addSample(e.x, e.y, e.z))
      .where((data) => data != null)
      .cast<StepData>();

  @override
  Future<void> startCounting() async => _analyzer.reset();

  @override
  Future<void> stopCounting() async {}

  @override
  Future<bool> requestPermissions() async {
    final activityStatus = await Permission.activityRecognition.request();

    // BODY_SENSORS ya no se concede en Android 16+ y el acelerómetro
    // no lo necesita: se solicita, pero solo se exige el permiso de
    // actividad física.
    await Permission.sensors.request();

    return activityStatus.isGranted;
  }
}

/// Algoritmo de conteo de pasos y tipo de actividad (portado de Kotlin).
///
/// 1. Calcula la magnitud del vector de aceleración `sqrt(x² + y² + z²)`.
/// 2. Cuenta un paso cuando la magnitud cruza hacia arriba [stepThreshold].
/// 3. Clasifica la actividad con el promedio móvil de las últimas
///    [historySize] magnitudes y solo la cambia si se repite
///    [confidenceRequired] veces seguidas.
/// 4. Emite un [StepData] cada [emitEvery] muestras (devuelve null en las
///    demás) para no saturar la UI.
class StepAnalyzer {
  StepAnalyzer({
    this.stepThreshold = 12,
    this.walkingThreshold = 10.5,
    this.runningThreshold = 13.5,
    this.historySize = 10,
    this.confidenceRequired = 3,
    this.emitEvery = 3,
  });

  final double stepThreshold;
  final double walkingThreshold;
  final double runningThreshold;
  final int historySize;
  final int confidenceRequired;
  final int emitEvery;

  final Queue<double> _history = Queue();
  int _stepCount = 0;
  double _lastMagnitude = 0;
  int _sampleCount = 0;
  ActivityType _lastActivity = ActivityType.stationary;
  int _confidence = 0;

  int get stepCount => _stepCount;

  void reset() {
    _history.clear();
    _stepCount = 0;
    _lastMagnitude = 0;
    _sampleCount = 0;
    _lastActivity = ActivityType.stationary;
    _confidence = 0;
  }

  StepData? addSample(double x, double y, double z) {
    final magnitude = math.sqrt(x * x + y * y + z * z);

    _history.addLast(magnitude);
    if (_history.length > historySize) _history.removeFirst();
    final average = _history.reduce((a, b) => a + b) / _history.length;

    if (magnitude > stepThreshold && _lastMagnitude <= stepThreshold) {
      _stepCount++;
    }
    _lastMagnitude = magnitude;

    final newActivity = average < walkingThreshold
        ? ActivityType.stationary
        : average < runningThreshold
        ? ActivityType.walking
        : ActivityType.running;

    _confidence = newActivity == _lastActivity ? _confidence + 1 : 0;
    final finalActivity = _confidence >= confidenceRequired
        ? newActivity
        : _lastActivity;
    _lastActivity = newActivity;

    _sampleCount++;
    if (_sampleCount < emitEvery) return null;
    _sampleCount = 0;

    return StepData(
      stepCount: _stepCount,
      activityType: finalActivity,
      magnitude: average,
    );
  }
}
