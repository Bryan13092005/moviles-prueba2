package com.rescate.montana.rescate_andinista

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.LocationManager
import android.os.Build
import android.os.CountDownTimer
import android.os.IBinder
import android.util.Log
import java.net.HttpURLConnection
import java.net.URL
import java.nio.charset.StandardCharsets
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.ArrayDeque
import kotlin.math.sqrt
import android.content.BroadcastReceiver

class AndinistaMonitoringService : Service(), SensorEventListener {
    private lateinit var sensorManager: SensorManager
    private lateinit var notificationManager: NotificationManager
    private lateinit var audioController: AlertAudioController
    private val samples = ArrayDeque<Double>()
    private var impactAt: Long? = null
    private var countdown: CountDownTimer? = null
    private var alerting = false

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        audioController = AlertAudioController(applicationContext)
        createChannels()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                prefs().edit().putBoolean(KEY_ACTIVE, false).apply()
                stopEverything()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_SAFE -> {
                confirmSafe()
                return START_STICKY
            }
        }

        if (intent?.hasExtra(EXTRA_URL) == true) {
            prefs().edit()
                .putString(KEY_URL, intent.getStringExtra(EXTRA_URL))
                .putString(KEY_ANON_KEY, intent.getStringExtra(EXTRA_KEY))
                .putBoolean(KEY_ACTIVE, true)
                .apply()
        }
        if (!prefs().getBoolean(KEY_ACTIVE, false)) {
            stopSelf()
            return START_NOT_STICKY
        }

        startForeground(MONITORING_ID, monitoringNotification())
        sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let {
            sensorManager.registerListener(
                this,
                it,
                SensorManager.SENSOR_DELAY_UI,
            )
        }
        return START_STICKY
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (alerting ||
            prefs().getBoolean(KEY_APP_FOREGROUND, true) ||
            event.sensor.type != Sensor.TYPE_ACCELEROMETER
        ) {
            return
        }

        val magnitude = sqrt(
            event.values[0] * event.values[0] +
                event.values[1] * event.values[1] +
                event.values[2] * event.values[2],
        ).toDouble()
        samples.addLast(magnitude)
        while (samples.size > 10) {
            samples.removeFirst()
        }
        val smoothed = samples.average()
        val now = System.currentTimeMillis()
        if (smoothed > 34.0) {
            impactAt = now
        }
        val impact = impactAt
        if (impact != null &&
            now - impact >= 2_000 &&
            smoothed in 8.2..11.2
        ) {
            impactAt = null
            beginCountdown()
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun beginCountdown() {
        if (alerting || !prefs().getBoolean(KEY_ACTIVE, false)) {
            return
        }
        alerting = true
        audioController.startAlert()
        countdown = object : CountDownTimer(20_000, 1_000) {
            override fun onTick(millisUntilFinished: Long) {
                val seconds = (millisUntilFinished + 999) / 1000
                notificationManager.notify(
                    ALERT_ID,
                    alertNotification(seconds.toInt()),
                )
            }

            override fun onFinish() {
                notificationManager.cancel(ALERT_ID)
                sendEmergency()
                alerting = false
                audioController.stopAlert()
                startForeground(MONITORING_ID, monitoringNotification())
            }
        }.start()
        notificationManager.notify(ALERT_ID, alertNotification(20))
    }

    private fun sendEmergency() {
        val url = prefs().getString(KEY_URL, null) ?: return
        val key = prefs().getString(KEY_ANON_KEY, null) ?: return
        val location = currentLocation()
        Thread {
            runCatching {
                postSupabase(
                    "$url/rest/v1/fall_events",
                    key,
                    """{"expedition_id":"EXP-COTOPAXI-01","andinista_id":"AND-01","latitude":${location.first},"longitude":${location.second},"detected_at":"${isoNow()}"}""",
                )
                postSupabase(
                    "$url/rest/v1/messages",
                    key,
                    """{"expedition_id":"EXP-COTOPAXI-01","sender_role":"sistema","sender_id":"AND-01","content":"ALERTA: no se recibió respuesta del andinista AND-01 tras una posible caída.","created_at":"${isoNow()}"}""",
                )
            }.onFailure {
                Log.e(TAG, "No se pudo enviar la alerta de caída.", it)
            }
        }.start()
    }

    private fun postSupabase(endpoint: String, key: String, body: String) {
        val connection = URL(endpoint).openConnection() as HttpURLConnection
        connection.requestMethod = "POST"
        connection.connectTimeout = 10_000
        connection.readTimeout = 10_000
        connection.doOutput = true
        connection.setRequestProperty("apikey", key)
        connection.setRequestProperty("Authorization", "Bearer $key")
        connection.setRequestProperty("Content-Type", "application/json")
        connection.setRequestProperty("Prefer", "return=minimal")
        connection.outputStream.use {
            it.write(body.toByteArray(StandardCharsets.UTF_8))
        }
        connection.responseCode
        connection.disconnect()
    }

    private fun currentLocation(): Pair<Double, Double> {
        val manager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val providers = arrayOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
        )
        val location = providers
            .asSequence()
            .mapNotNull {
                runCatching { manager.getLastKnownLocation(it) }.getOrNull()
            }
            .maxByOrNull { it.time }
        return Pair(location?.latitude ?: -0.6772, location?.longitude ?: -78.4366)
    }

    private fun monitoringNotification(): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            1,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, MONITORING_CHANNEL)
            .setContentTitle("Monitoreo de Andinista activo")
            .setContentText("La detección de caídas continúa fuera de la app.")
            .setSmallIcon(android.R.drawable.ic_menu_compass)
            .setContentIntent(openIntent)
            .setOngoing(true)
            .build()
    }

    private fun alertNotification(seconds: Int): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            2,
            Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val safeIntent = PendingIntent.getBroadcast(
            this,
            3,
            Intent(this, ConfirmSafeReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, ALERT_CHANNEL)
            .setContentTitle("POSIBLE CAÍDA")
            .setContentText("La alerta se enviará en ${seconds}s")
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentIntent(openIntent)
            .setFullScreenIntent(openIntent, true)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setPriority(Notification.PRIORITY_MAX)
            .addAction(
                Notification.Action.Builder(
                    null,
                    "ESTOY BIEN",
                    safeIntent,
                ).build(),
            )
            .build()
    }

    internal fun confirmSafe() {
        countdown?.cancel()
        countdown = null
        alerting = false
        audioController.stopAlert()
        notificationManager.cancel(ALERT_ID)
        sendSafeMessage()
        startForeground(MONITORING_ID, monitoringNotification())
    }

    private fun sendSafeMessage() {
        val url = prefs().getString(KEY_URL, null) ?: return
        val key = prefs().getString(KEY_ANON_KEY, null) ?: return
        Thread {
            runCatching {
                postSupabase(
                    "$url/rest/v1/messages",
                    key,
                    """{"expedition_id":"EXP-COTOPAXI-01","sender_role":"sistema","sender_id":"AND-01","content":"El andinista AND-01 confirmó que está bien.","created_at":"${isoNow()}"}""",
                )
            }.onFailure {
                Log.e(TAG, "No se pudo enviar la confirmación segura.", it)
            }
        }.start()
    }

    private fun stopEverything() {
        countdown?.cancel()
        sensorManager.unregisterListener(this)
        audioController.stopAlert()
        notificationManager.cancelAll()
    }

    override fun onDestroy() {
        stopEverything()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun prefs() =
        getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        notificationManager.createNotificationChannel(
            NotificationChannel(
                MONITORING_CHANNEL,
                "Monitoreo del Andinista",
                NotificationManager.IMPORTANCE_LOW,
            ),
        )
        notificationManager.createNotificationChannel(
            NotificationChannel(
                ALERT_CHANNEL,
                "Alertas de caída",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Cuenta regresiva crítica de una posible caída."
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            },
        )
    }

    private fun isoNow(): String =
        SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }.format(Date())

    companion object {
        const val ACTION_STOP = "stop_andinista_monitoring"
        const val ACTION_SAFE = "confirm_andinista_safe"
        private const val EXTRA_URL = "supabase_url"
        private const val EXTRA_KEY = "supabase_anon_key"
        private const val PREFERENCES = "andinista_monitoring"
        private const val KEY_ACTIVE = "active"
        private const val KEY_APP_FOREGROUND = "app_foreground"
        private const val KEY_URL = "url"
        private const val KEY_ANON_KEY = "anon_key"
        private const val MONITORING_CHANNEL = "andinista_monitoring"
        private const val ALERT_CHANNEL = "fall_alert"
        private const val MONITORING_ID = 4101
        private const val ALERT_ID = 4102
        private const val TAG = "AndinistaService"

        fun start(context: Context, supabaseUrl: String, supabaseAnonKey: String) {
            val intent = Intent(context, AndinistaMonitoringService::class.java)
                .putExtra(EXTRA_URL, supabaseUrl)
                .putExtra(EXTRA_KEY, supabaseAnonKey)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ACTIVE, false)
                .apply()
            context.stopService(
                Intent(context, AndinistaMonitoringService::class.java),
            )
        }

        fun setAppForeground(context: Context, foreground: Boolean) {
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_APP_FOREGROUND, foreground)
                .apply()
        }
    }
}

class ConfirmSafeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val serviceIntent =
            Intent(context, AndinistaMonitoringService::class.java)
                .setAction(AndinistaMonitoringService.ACTION_SAFE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
