import 'dart:async';

import '../../auth/domain/entities/step_data.dart' show ActivityType;

/// Anuncia por voz los cambios de actividad aplicando un DEBOUNCE.
///
/// El stream del detector emite cada ~500 ms y puede parpadear
/// (walking, walking, running, walking...). Si hablara en cada cambio, la
/// app diría cosas sin sentido. Reglas:
///
/// 1. Un estado solo se anuncia si se mantiene estable durante
///    [stabilityTime]. Si cambia antes, el contador se reinicia.
/// 2. Solo se anuncia si es DIFERENTE al último estado ya anunciado.
///
/// [stabilityTime] se deja configurable porque la calidad del sensor cambia
/// de un móvil a otro: aquí se usa 2 s como valor de medición inicial.
class ActivityAnnouncer {
  final Duration stabilityTime;

  /// Función que dice el mensaje en voz alta (por ejemplo,
  /// `SpeechService.speak`).
  final Future<void> Function(String message) onAnnounce;

  ActivityAnnouncer({
    this.stabilityTime = const Duration(seconds: 2),
    required this.onAnnounce,
  });

  StreamSubscription<ActivityType>? _subscription;
  Timer? _timer;
  ActivityType? _candidate;
  ActivityType? _lastAnnounced;

  /// Último estado anunciado (null si aún no se anunció ninguno).
  ActivityType? get lastAnnounced => _lastAnnounced;

  /// Empieza a escuchar el stream del detector.
  void attach(Stream<ActivityType> stream) {
    _subscription?.cancel();
    _subscription = stream.listen(onActivity);
  }

  /// Procesa una lectura de actividad. Pública para poder probarla.
  void onActivity(ActivityType activity) {
    // Mismo candidato que ya se está midiendo: el temporizador sigue.
    if (activity == _candidate) return;

    // Cambió el candidato: se reinicia la espera.
    _candidate = activity;
    _timer?.cancel();

    // Si volvió al estado ya anunciado, no hay nada que decir.
    if (activity == _lastAnnounced) return;

    _timer = Timer(stabilityTime, () {
      final previous = _lastAnnounced;
      _lastAnnounced = activity;
      onAnnounce(messageFor(activity, previous));
    });
  }

  /// Detiene la escucha y olvida el estado, para que al volver a iniciar se
  /// anuncie de nuevo el primer estado estable.
  Future<void> reset() async {
    // El estado se limpia primero (de forma síncrona) para que quede
    // consistente aunque nadie espere el Future.
    _timer?.cancel();
    _timer = null;
    _candidate = null;
    _lastAnnounced = null;
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  /// Mensaje en español según el cambio de estado.
  static String messageFor(ActivityType current, ActivityType? previous) {
    switch (current) {
      case ActivityType.running:
        return 'Estás corriendo';
      case ActivityType.walking:
        return previous == ActivityType.running
            ? 'Cambiaste a caminata'
            : 'Estás caminando';
      case ActivityType.stationary:
        return previous == null ? 'Estás quieto' : 'Te has detenido';
    }
  }
}
