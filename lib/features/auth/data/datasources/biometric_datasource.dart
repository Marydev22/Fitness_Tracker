import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../core/platform/biometric_api.g.dart';
import '../../domain/entities/auth_result.dart';

/// DataSource para autenticación biométrica usando Pigeon.
///
/// - Antes: MethodChannel con nombres de método escritos a mano
///   ('checkBiometricSupport', 'authenticate') y resultados `dynamic`.
/// - Ahora: [BiometricHostApi] es código GENERADO por Pigeon a partir de
///   `pigeons/biometric_api.dart`, con los mismos tipos en Dart y Kotlin.
///   Un error de nombre o de tipo se detecta al compilar.
abstract class BiometricDataSource {
  Future<bool> canAuthenticate();
  Future<AuthResult> authenticate();
}

class BiometricDataSourceImpl implements BiometricDataSource {
  BiometricDataSourceImpl({BiometricHostApi? api})
    : _api = api ?? BiometricHostApi();

  final BiometricHostApi _api;

  @override
  Future<bool> canAuthenticate() async {
    try {
      return await _api.canAuthenticate();
    } on PlatformException catch (e) {
      debugPrint('Error verificando biometría: ${e.message}');
      return false;
    }
  }

  @override
  Future<AuthResult> authenticate() async {
    try {
      final success = await _api.authenticate(
        BiometricPromptConfig(
          title: 'Autenticación Biométrica',
          subtitle: 'Usa tu huella dactilar',
          description: 'Coloca tu dedo en el sensor',
          cancelText: 'Cancelar',
        ),
      );
      return AuthResult(
        success: success,
        message: success ? 'Autenticación exitosa' : 'Autenticación fallida',
      );
    } on PlatformException catch (e) {
      return AuthResult(success: false, message: 'Error: ${e.message}');
    }
  }
}
