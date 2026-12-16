package com.rescate.montana.rescate_andinista

import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator

class AlertAudioController(context: Context) {
    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private var toneGenerator: ToneGenerator? = null

    fun startAlert() {
        forceMaximumVolume(AudioManager.STREAM_ALARM)
        forceMaximumVolume(AudioManager.STREAM_MUSIC)

        toneGenerator?.stopTone()
        toneGenerator?.release()
        toneGenerator =
            ToneGenerator(AudioManager.STREAM_ALARM, ToneGenerator.MAX_VOLUME).apply {
                startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, 20_000)
            }
    }

    fun stopAlert() {
        toneGenerator?.stopTone()
        toneGenerator?.release()
        toneGenerator = null
    }

    private fun forceMaximumVolume(streamType: Int) {
        audioManager.setStreamVolume(
            streamType,
            audioManager.getStreamMaxVolume(streamType),
            0
        )
    }
}
