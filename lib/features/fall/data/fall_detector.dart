import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Detecta caídas con los datos crudos del acelerómetro (`sensors_plus`).
///
/// Algoritmo en 2 etapas para reducir falsos positivos:
///
/// 1. IMPACTO: la magnitud `sqrt(x²+y²+z²)` supera [impactThreshold].
///    Reposo ≈ 9.8 m/s² (1 g). Caminar llega a ~12-15 m/s² y correr a
///    ~20 m/s². Un impacto de caída supera con facilidad 2.5 g (≈ 25 m/s²).
///
/// 2. INMOVILIDAD POSTERIOR: un pico aislado puede ser un golpe, un
///    manotazo o un salto. Tras el impacto se esperan [settleTime] (el
///    rebote) y luego se observa una ventana de [confirmationWindow]. Si el
///    móvil casi no se mueve (desviación estándar < [stillnessThreshold])
///    se confirma la caída. Si el usuario sigue moviéndose con normalidad,
///    se descarta.
///
/// Además hay un [cooldown] para no disparar varias alertas por la misma
/// caída.
class FallDetector {
  /// Magnitud (m/s²) a partir de la cual se considera un impacto.
  final double impactThreshold;

  /// Desviación estándar máxima (m/s²) para considerar "inmóvil".
  final double stillnessThreshold;

  /// Tiempo tras el impacto que se ignora (rebotes).
  final Duration settleTime;

  /// Ventana en la que se comprueba la inmovilidad.
  final Duration confirmationWindow;

  /// Tiempo mínimo entre dos alertas.
  final Duration cooldown;

  FallDetector({
    this.impactThreshold = 25.0,
    this.stillnessThreshold = 1.0,
    this.settleTime = const Duration(milliseconds: 500),
    this.confirmationWindow = const Duration(seconds: 1),
    this.cooldown = const Duration(seconds: 10),
  });

  final StreamController<void> _controller = StreamController<void>.broadcast();
  StreamSubscription<AccelerometerEvent>? _subscription;

  DateTime? _impactTime;
  DateTime? _lastFall;
  final List<double> _postImpact = [];

  /// Emite un evento cada vez que se confirma una caída.
  Stream<void> get onFall => _controller.stream;

  bool get isRunning => _subscription != null;

  void start() {
    if (_subscription != null) return;
    _subscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval, // ~50 Hz
    ).listen((e) {
      processSample(
        DateTime.now(),
        math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z),
      );
    });
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _reset();
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }

  void _reset() {
    _impactTime = null;
    _postImpact.clear();
  }

  /// Procesa una muestra. Es pública para poder probar el algoritmo sin
  /// sensor.
  void processSample(DateTime time, double magnitude) {
    final lastFall = _lastFall;
    if (lastFall != null && time.difference(lastFall) < cooldown) return;

    final impactTime = _impactTime;

    // Etapa 1: esperando un impacto.
    if (impactTime == null) {
      if (magnitude >= impactThreshold) {
        _impactTime = time;
        _postImpact.clear();
      }
      return;
    }

    // Etapa 2: ignorar el rebote y luego recoger la ventana de inmovilidad.
    final elapsed = time.difference(impactTime);
    if (elapsed < settleTime) return;

    _postImpact.add(magnitude);

    if (elapsed >= settleTime + confirmationWindow) {
      final still = _stdDev(_postImpact) < stillnessThreshold;
      _reset();
      if (still) {
        _lastFall = time;
        _controller.add(null);
      }
    }
  }

  double _stdDev(List<double> values) {
    if (values.length < 2) return double.infinity;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) /
            values.length;
    return math.sqrt(variance);
  }
}
