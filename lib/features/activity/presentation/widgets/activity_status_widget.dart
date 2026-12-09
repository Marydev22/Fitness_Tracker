import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/speech/speech_service.dart';
import '../../../auth/domain/entities/step_data.dart' show ActivityType;
import '../../data/activity_detector.dart';
import '../../domain/activity_announcer.dart';

/// Muestra en tiempo real la actividad detectada con `sensors_plus`.
class ActivityStatusWidget extends StatefulWidget {
  const ActivityStatusWidget({super.key});

  @override
  State<ActivityStatusWidget> createState() => _ActivityStatusWidgetState();
}

class _ActivityStatusWidgetState extends State<ActivityStatusWidget> {
  final ActivityDetector _detector = ActivityDetector();
  final SpeechService _speech = SpeechService();

  // Debounce: el estado debe mantenerse 1 s antes de anunciarse. Con 2 s la
  // voz tardaba ~4 s en responder (límite: 3 s); ajustar según la calidad
  // del sensor del móvil.
  late final ActivityAnnouncer _announcer = ActivityAnnouncer(
    stabilityTime: const Duration(seconds: 1),
    onAnnounce: (message) => _speech.speak(message),
  );
  StreamSubscription<ActivityType>? _subscription;
  ActivityType? _current;
  bool _isDetecting = false;

  @override
  void dispose() {
    _subscription?.cancel();
    _announcer.reset();
    _detector.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _testVoice() async {
    final ok = await _speech.speak('Hola, la voz en español funciona');
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hay voz en español instalada. '
            'Instálala en Ajustes → Salida de texto a voz.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggle() async {
    if (_isDetecting) {
      await _subscription?.cancel();
      await _announcer.reset();
      await _speech.stop();
      await _detector.stop();
      if (!mounted) return;
      setState(() {
        _isDetecting = false;
        _current = null;
      });
      return;
    }

    // Permiso en tiempo de ejecución antes de usar los sensores.
    final status = await Permission.activityRecognition.request();
    if (!status.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permiso de actividad física denegado'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _detector.start();
    _announcer.attach(_detector.activityStream);
    _subscription = _detector.activityStream.listen((activity) {
      if (!mounted) return;
      setState(() => _current = activity);
    });

    if (!mounted) return;
    setState(() => _isDetecting = true);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Actividad',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _toggle,
                  icon: Icon(_isDetecting ? Icons.stop : Icons.play_arrow),
                  label: Text(_isDetecting ? 'Detener' : 'Iniciar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isDetecting ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const Divider(),
            Icon(_icon(_current), size: 64, color: const Color(0xFF6366F1)),
            const SizedBox(height: 8),
            Text(
              _label(_current),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
            // Botón de prueba de la voz (se puede quitar antes de la entrega).
            TextButton.icon(
              onPressed: _testVoice,
              icon: const Icon(Icons.volume_up),
              label: const Text('Probar voz'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _icon(ActivityType? type) {
    switch (type) {
      case ActivityType.walking:
        return Icons.directions_walk;
      case ActivityType.running:
        return Icons.directions_run;
      case ActivityType.stationary:
        return Icons.accessibility_new;
      case null:
        return Icons.help_outline;
    }
  }

  String _label(ActivityType? type) {
    switch (type) {
      case ActivityType.walking:
        return 'Caminando';
      case ActivityType.running:
        return 'Corriendo';
      case ActivityType.stationary:
        return 'Quieto';
      case null:
        return _isDetecting ? 'Detectando...' : 'Presiona Iniciar';
    }
  }
}
