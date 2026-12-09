import 'package:fitness_tracker/core/speech/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// TTS falso: registra las llamadas y simula qué idiomas existen.
class FakeTts extends FlutterTts {
  final Set<String> installed;
  final List<String> calls = [];

  FakeTts(this.installed);

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async => 1;

  @override
  Future<dynamic> isLanguageAvailable(String language) async =>
      installed.contains(language);

  @override
  Future<dynamic> setLanguage(String language) async {
    calls.add('lang:$language');
    return 1;
  }

  @override
  Future<dynamic> setSpeechRate(double rate) async => 1;

  @override
  Future<dynamic> setVolume(double volume) async => 1;

  @override
  Future<dynamic> setPitch(double pitch) async => 1;

  @override
  Future<dynamic> stop() async {
    calls.add('stop');
    return 1;
  }

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    calls.add('speak:$text');
    return 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('usa es-ES cuando está disponible y habla', () async {
    final tts = FakeTts({'es-ES', 'es-MX'});
    final service = SpeechService(tts: tts);

    expect(await service.speak('Estás corriendo'), isTrue);
    expect(tts.calls, contains('lang:es-ES'));
    expect(tts.calls, contains('speak:Estás corriendo'));
  });

  test('cae a es-MX si no hay es-ES', () async {
    final tts = FakeTts({'es-MX'});
    final service = SpeechService(tts: tts);

    expect(await service.speak('Hola'), isTrue);
    expect(tts.calls, contains('lang:es-MX'));
  });

  test('sin voz en español no habla y devuelve false', () async {
    final tts = FakeTts({'en-US'});
    final service = SpeechService(tts: tts);

    expect(await service.speak('Hola'), isFalse);
    expect(service.spanishAvailable, isFalse);
    expect(tts.calls.where((c) => c.startsWith('speak')), isEmpty);
  });

  test('interrumpe lo anterior antes de hablar', () async {
    final tts = FakeTts({'es-ES'});
    final service = SpeechService(tts: tts);

    await service.speak('Uno');
    expect(tts.calls.indexOf('stop'), lessThan(tts.calls.indexOf('speak:Uno')));
  });
}
