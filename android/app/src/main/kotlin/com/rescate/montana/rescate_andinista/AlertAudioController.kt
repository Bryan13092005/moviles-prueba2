package com.rescate.montana.rescate_andinista

import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper

class AlertAudioController(context: Context) {
    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val handler = Handler(Looper.getMainLooper())
    private var toneGenerator: ToneGenerator? = null
    private val beepCycle = object : Runnable {
        override fun run() {
            playThreeBeeps()
            handler.postDelayed(this, 2_000)
        }
    }

    fun startAlert() {
        forceMaximumVolume(AudioManager.STREAM_ALARM)
        forceMaximumVolume(AudioManager.STREAM_MUSIC)

        toneGenerator?.stopTone()
        toneGenerator?.release()
        toneGenerator =
            ToneGenerator(AudioManager.STREAM_ALARM, ToneGenerator.MAX_VOLUME)
        handler.removeCallbacks(beepCycle)
        handler.post(beepCycle)
    }

    fun stopAlert() {
        handler.removeCallbacksAndMessages(null)
        toneGenerator?.stopTone()
        toneGenerator?.release()
        toneGenerator = null
    }

    private fun playThreeBeeps() {
        repeat(3) { index ->
            handler.postDelayed({
                toneGenerator?.startTone(
                    ToneGenerator.TONE_PROP_BEEP,
                    120,
                )
            }, index * 180L)
        }
    }

    private fun forceMaximumVolume(streamType: Int) {
        audioManager.setStreamVolume(
            streamType,
            audioManager.getStreamMaxVolume(streamType),
            0
        )
    }
}
