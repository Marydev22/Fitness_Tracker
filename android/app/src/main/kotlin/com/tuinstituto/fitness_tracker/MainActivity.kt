package com.tuinstituto.fitness_tracker

import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * MainActivity: punto de entrada de la aplicación Android.
 *
 * - Extiende FlutterFragmentActivity (necesario para BiometricPrompt).
 * - Ya no registra MethodChannel/EventChannel a mano:
 *     * Biometría  -> Pigeon (BiometricApi.g.kt, generado desde pigeons/).
 *     * GPS        -> plugin geolocator (se registra solo).
 *     * Sensores   -> plugin sensors_plus (se registra solo).
 */
class MainActivity : FlutterFragmentActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Pigeon: conecta la implementación nativa con la clase Dart generada.
        BiometricHostApi.setUp(
            flutterEngine.dartExecutor.binaryMessenger,
            BiometricHostApiImpl(this),
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        BiometricHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, null)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

/**
 * Implementación de la interfaz que Pigeon generó a partir de
 * pigeons/biometric_api.dart. Los tipos (Boolean, BiometricPromptConfig)
 * están garantizados: no hay que leer mapas ni nombres de método a mano.
 */
private class BiometricHostApiImpl(
    private val activity: FlutterFragmentActivity,
) : BiometricHostApi {

    override fun canAuthenticate(): Boolean {
        val result = BiometricManager.from(activity)
            .canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG)
        return result == BiometricManager.BIOMETRIC_SUCCESS
    }

    /**
     * Pigeon genera los métodos @async como `suspend fun`: se suspende hasta
     * que el BiometricPrompt llama a uno de sus callbacks.
     */
    override suspend fun authenticate(config: BiometricPromptConfig): Boolean =
        suspendCancellableCoroutine { continuation ->
            val promptInfo = BiometricPrompt.PromptInfo.Builder()
                .setTitle(config.title)
                .setSubtitle(config.subtitle)
                .setDescription(config.description)
                .setNegativeButtonText(config.cancelText)
                .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                .build()

            val prompt = BiometricPrompt(
                activity,
                ContextCompat.getMainExecutor(activity),
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        result: BiometricPrompt.AuthenticationResult,
                    ) {
                        if (continuation.isActive) continuation.resume(true)
                    }

                    override fun onAuthenticationError(
                        errorCode: Int,
                        errString: CharSequence,
                    ) {
                        // Cancelado por el usuario, demasiados intentos, etc.
                        if (continuation.isActive) continuation.resume(false)
                    }

                    // onAuthenticationFailed: huella no reconocida; el diálogo
                    // sigue abierto y el usuario puede reintentar.
                },
            )

            continuation.invokeOnCancellation { prompt.cancelAuthentication() }
            prompt.authenticate(promptInfo)
        }
}
