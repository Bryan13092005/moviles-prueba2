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

                    "startAndinistaSession" -> {
                        val supabaseUrl =
                            call.argument<String>("supabaseUrl")
                                ?.trimEnd('/')
                                .orEmpty()
                        val supabaseAnonKey =
                            call.argument<String>("supabaseAnonKey").orEmpty()
                        if (supabaseUrl.isBlank() || supabaseAnonKey.isBlank()) {
                            result.error(
                                "missing_configuration",
                                "Falta la configuración de Supabase para el monitoreo.",
                                null,
                            )
                        } else {
                            AndinistaMonitoringService.start(
                                applicationContext,
                                supabaseUrl,
                                supabaseAnonKey,
                            )
                            result.success(null)
                        }
                    }

                    "stopAndinistaSession" -> {
                        AndinistaMonitoringService.stop(applicationContext)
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

    override fun onStart() {
        super.onStart()
        AndinistaMonitoringService.setAppForeground(applicationContext, true)
    }

    override fun onStop() {
        AndinistaMonitoringService.setAppForeground(applicationContext, false)
        super.onStop()
    }

    companion object {
        private const val CHANNEL = "com.rescate.montana/alert_audio"
    }
}
