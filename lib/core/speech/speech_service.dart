import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Servicio de síntesis de voz en español basado en `flutter_tts`.
///
/// Usa el motor de voz del sistema (Android TextToSpeech), por lo que
/// funciona sin internet siempre que el móvil tenga instalada la voz en
/// español.
class SpeechService {
  final FlutterTts _tts;

  /// Idioma preferido, con alternativas por si el móvil no tiene es-ES.
  static const List<String> _languages = ['es-ES', 'es-MX', 'es-US', 'es'];

  bool _initialized = false;
  bool _spanishAvailable = false;

  SpeechService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  /// `true` si se encontró una voz en español en el dispositivo.
  bool get spanishAvailable => _spanishAvailable;

  /// Configura el motor. Se llama automáticamente en el primer [speak].
  Future<void> init() async {
    if (_initialized) return;

    try {
      // Esperar a que termine cada frase antes de devolver el control.
      await _tts.awaitSpeakCompletion(true);

      for (final language in _languages) {
        final available = await _tts.isLanguageAvailable(language);
        if (available == true || available == 1) {
          await _tts.setLanguage(language);
          _spanishAvailable = true;
          break;
        }
      }

      await _tts.setSpeechRate(0.5); // velocidad normal (0.0 - 1.0)
      await _tts.setVolume(1.0); // volumen máximo de la app
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('Error iniciando TTS: $e');
    }

    _initialized = true;
  }

  /// Dice [text] en voz alta. Si ya hay algo sonando, lo interrumpe para
  /// que un aviso nuevo no se solape con uno viejo.
  ///
  /// Devuelve `false` si no hay voz en español disponible.
  Future<bool> speak(String text) async {
    await init();
    if (!_spanishAvailable) return false;

    try {
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (e) {
      debugPrint('Error al hablar: $e');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Error al detener TTS: $e');
    }
  }
}
