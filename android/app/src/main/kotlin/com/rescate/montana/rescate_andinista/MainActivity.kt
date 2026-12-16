package com.rescate.montana.rescate_andinista

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var alertAudioController: AlertAudioController

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        alertAudioController = AlertAudioController(applicationContext)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "startAlert" -> {
                        alertAudioController.startAlert()
                        result.success(null)
                    }

                    "stopAlert" -> {
                        alertAudioController.stopAlert()
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            } catch (error: SecurityException) {
                result.error(
                    "audio_permission",
                    "Android no permitió elevar el volumen de la alerta.",
                    error.message,
                )
            }
        }
    }

    override fun onDestroy() {
        if (::alertAudioController.isInitialized) {
            alertAudioController.stopAlert()
        }
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "com.rescate.montana/alert_audio"
    }
}
