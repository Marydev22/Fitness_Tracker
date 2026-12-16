// Definición de la API de biometría para Pigeon.
//
// Pigeon genera, a partir de este archivo, el código de comunicación
// Flutter <-> Android con tipos seguros (sustituye al MethodChannel manual):
//   - lib/core/platform/biometric_api.g.dart          (lado Flutter)
//   - android/.../fitness_tracker/BiometricApi.g.kt   (lado Android)
//
// Para regenerar tras cambiar este archivo:
//   dart run pigeon --input pigeons/biometric_api.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/platform/biometric_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/com/tuinstituto/fitness_tracker/BiometricApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.tuinstituto.fitness_tracker'),
    dartPackageName: 'fitness_tracker',
  ),
)
/// Textos que muestra el diálogo biométrico nativo.
class BiometricPromptConfig {
  BiometricPromptConfig({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.cancelText,
  });

  String title;
  String subtitle;
  String description;
  String cancelText;
}

/// API implementada en Android (HostApi) e invocada desde Flutter.
@HostApi()
abstract class BiometricHostApi {
  /// true si el dispositivo tiene biometría fuerte configurada.
  bool canAuthenticate();

  /// Muestra el BiometricPrompt. Es asíncrona porque el resultado llega
  /// en un callback de Android cuando el usuario termina.
  @async
  bool authenticate(BiometricPromptConfig config);
}
