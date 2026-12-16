import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Acceso centralizado a las variables del archivo `.env`.
///
/// `flutter_dotenv` empaqueta el `.env` como asset (ver `pubspec.yaml`) y lo
/// lee en tiempo de ejecución con [load]. Así no hace falta pasar
/// `--dart-define` al compilar.
class Env {
  Env._();

  static Future<void> load() => dotenv.load(fileName: '.env');

  static String get supabaseUrl => _required('SUPABASE_URL');
  static String get supabasePublishableKey =>
      _required('SUPABASE_PUBLISHABLE_KEY');

  static String _required(String name) {
    final value = dotenv.maybeGet(name);
    if (value == null || value.isEmpty) {
      throw StateError('Falta la variable $name en el archivo .env');
    }
    return value;
  }
}
