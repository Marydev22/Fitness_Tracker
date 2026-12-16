# Fitness Tracker

App de fitness en Flutter que usa plugins, Pigeon y Supabase.

| Funcionalidad | Implementación |
| --- | --- |
| Autenticación biométrica | **Pigeon** (`pigeons/biometric_api.dart` → código generado en Dart y Kotlin) |
| GPS y ruta | Plugin **geolocator** |
| Pasos, actividad y caídas | Plugin **sensors_plus** (acelerómetro) |
| Historial de actividad (CRUD) | **Supabase** (`supabase_flutter`) |
| Variables de entorno | **flutter_dotenv** (`.env`) |

## Puesta en marcha

1. Copia `.env.example` como `.env` y rellena la URL y la clave *publishable*
   de tu proyecto Supabase (Project Settings → API Keys). El `.env` no se sube
   a git.
2. En Supabase, abre **SQL Editor** y ejecuta `supabase/schema.sql` (crea la
   tabla `activity_records` y sus políticas RLS).
3. Ejecuta la app:

   ```
   flutter pub get
   flutter run
   ```

`flutter_dotenv` empaqueta el `.env` como asset (declarado en `pubspec.yaml`)
y lo lee al arrancar, así que **no hace falta `--dart-define`**. Si cambias el
`.env`, reinicia la app por completo (el hot reload no vuelve a leer assets).

## Regenerar el código de Pigeon

Tras modificar `pigeons/biometric_api.dart`:

```
dart run pigeon --input pigeons/biometric_api.dart
```

Genera `lib/core/platform/biometric_api.g.dart` y
`android/app/src/main/kotlin/com/tuinstituto/fitness_tracker/BiometricApi.g.kt`.
La implementación nativa está en `MainActivity.kt` (`BiometricHostApiImpl`).

## Historial de actividad

Botón de historial en la barra superior de la pantalla principal:

- **Crear**: botón +, o "Guardar en historial" al terminar una ruta GPS.
- **Leer**: lista ordenada por fecha con totales; desliza hacia abajo para
  recargar.
- **Actualizar**: toca un registro.
- **Eliminar**: desliza un registro hacia la izquierda.
