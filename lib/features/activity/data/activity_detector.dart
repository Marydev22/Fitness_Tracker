import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import '../../auth/domain/entities/step_data.dart' show ActivityType;

/// Detecta la actividad física (quieto / caminando / corriendo) a partir de
/// los datos crudos del acelerómetro usando el paquete `sensors_plus`.
///
/// Cómo funciona:
/// 1. Por cada lectura (x, y, z) se calcula la magnitud del vector:
///    `sqrt(x² + y² + z²)`. Con el móvil quieto vale ~9.8 m/s² (gravedad).
/// 2. Se guarda en una ventana deslizante de ~1 segundo.
/// 3. Se calcula la DESVIACIÓN ESTÁNDAR de esa ventana. Mide cuánto se agita
///    el móvil, sin importar cómo esté orientado, así que es más robusta que
///    el promedio (que siempre ronda 9.8 aunque el usuario corra).
/// 4. Se compara contra dos umbrales para clasificar.
///
/// IMPORTANTE: este detector emite la actividad "cruda". El debounce (evitar
/// avisos repetidos o falsos) se aplica después, en otra capa.
class ActivityDetector {
  /// Por debajo de este valor (m/s²) se considera que el usuario está quieto.
  final double stationaryThreshold;

  /// Por encima de este valor (m/s²) se considera que el usuario corre.
  /// Entre ambos umbrales se considera que camina.
  final double runningThreshold;

  /// Duración de la ventana de análisis.
  final Duration window;

  /// Cada cuánto se emite una clasificación.
  final Duration emitInterval;

  ActivityDetector({
    this.stationaryThreshold = 1.0,
    this.runningThreshold = 4.5,
    this.window = const Duration(seconds: 1),
    this.emitInterval = const Duration(milliseconds: 500),
  });

  StreamSubscription<AccelerometerEvent>? _subscription;
  final StreamController<ActivityType> _controller =
      StreamController<ActivityType>.broadcast();

  // Ventana deslizante de (instante, magnitud).
  final Queue<(DateTime, double)> _samples = Queue();
  DateTime _lastEmit = DateTime.fromMillisecondsSinceEpoch(0);

  /// Stream con la actividad detectada (sin debounce).
  Stream<ActivityType> get activityStream => _controller.stream;

  bool get isRunning => _subscription != null;

  void start() {
    if (_subscription != null) return;

    _subscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval, // ~50 Hz
    ).listen(
      _onEvent,
      onError: _controller.addError,
    );
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _samples.clear();
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }

  void _onEvent(AccelerometerEvent e) {
    final now = DateTime.now();
    final magnitude = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);

    _samples.addLast((now, magnitude));

    // Descartar muestras fuera de la ventana.
    while (_samples.isNotEmpty && now.difference(_samples.first.$1) > window) {
      _samples.removeFirst();
    }

    // Esperar a tener una ventana casi completa antes de clasificar.
    final span = now.difference(_samples.first.$1);
    if (span < window * 0.8) return;

    if (now.difference(_lastEmit) < emitInterval) return;
    _lastEmit = now;

    _controller.add(classify(_samples.map((s) => s.$2).toList()));
  }

  /// Clasifica una lista de magnitudes. Es pública y pura para poder
  /// probarla sin sensor.
  ActivityType classify(List<double> magnitudes) {
    if (magnitudes.length < 2) return ActivityType.stationary;

    final mean = magnitudes.reduce((a, b) => a + b) / magnitudes.length;
    final variance = magnitudes
            .map((m) => (m - mean) * (m - mean))
            .reduce((a, b) => a + b) /
        magnitudes.length;
    final stdDev = math.sqrt(variance);

    if (stdDev < stationaryThreshold) return ActivityType.stationary;
    if (stdDev < runningThreshold) return ActivityType.walking;
    return ActivityType.running;
  }
}
