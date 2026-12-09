import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/speech/speech_service.dart';
import '../../data/fall_detector.dart';
import 'fall_alert_dialog.dart';

/// Tarjeta para activar la detección de caídas. Al detectar una caída
/// muestra de inmediato el diálogo "¿Estás bien?".
class FallDetectionWidget extends StatefulWidget {
  const FallDetectionWidget({super.key});

  @override
  State<FallDetectionWidget> createState() => _FallDetectionWidgetState();
}

class _FallDetectionWidgetState extends State<FallDetectionWidget> {
  final FallDetector _detector = FallDetector();
  final SpeechService _speech = SpeechService();
  StreamSubscription<void>? _subscription;
  bool _isActive = false;
  bool _dialogOpen = false;

  @override
  void dispose() {
    _subscription?.cancel();
    _detector.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isActive) {
      await _subscription?.cancel();
      await _detector.stop();
      if (!mounted) return;
      setState(() => _isActive = false);
      return;
    }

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
    _subscription = _detector.onFall.listen((_) => _showFallDialog());

    if (!mounted) return;
    setState(() => _isActive = true);
  }

  Future<void> _showFallDialog() async {
    if (!mounted || _dialogOpen) return;
    _dialogOpen = true;

    // Aviso por voz inmediato, al mismo tiempo que aparece el diálogo.
    _speech.speak('Se detectó una caída. ¿Estás bien?');

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const FallAlertDialog(),
    );

    // El usuario confirmó: se corta la voz si seguía sonando.
    _speech.stop();
    _dialogOpen = false;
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
                  'Detección de caídas',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _toggle,
                  icon: Icon(_isActive ? Icons.stop : Icons.shield),
                  label: Text(_isActive ? 'Desactivar' : 'Activar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isActive ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _isActive ? 'Vigilando caídas...' : 'Desactivado',
              style: TextStyle(
                color: _isActive ? Colors.green : Colors.grey,
              ),
            ),
            // Botón de prueba: permite ver el diálogo sin tener que dejar
            // caer el móvil (útil en el emulador).
            TextButton(
              onPressed: _showFallDialog,
              child: const Text('Simular caída (prueba)'),
            ),
          ],
        ),
      ),
    );
  }
}
