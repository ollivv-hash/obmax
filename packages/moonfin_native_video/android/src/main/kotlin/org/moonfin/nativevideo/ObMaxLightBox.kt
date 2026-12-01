package org.moonfin.nativevideo

import android.os.Debug
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.media3.exoplayer.DefaultLoadControl

/**
 * OB Max: playback settings for "light boxes", Android TV boxes short on
 * memory (low-RAM flag, 2 GB or less, or a Vivante GPU). The app decides and
 * sets [enabled] at startup (ObMaxDevice); every other device keeps the
 * upstream behaviour untouched.
 *
 * On a 1.5 GB box the low memory killer took the app down in the foreground
 * about two seconds after a 4K HEVC decoder came up. The upstream byte budget
 * is a third of the Java heap (about 43 MB with a 128 MB heap) and the
 * decoder's own buffers come on top of it.
 */
object ObMaxLightBox {
    private const val TAG = "ObMaxLightBox"

    @Volatile
    @JvmStatic
    var enabled: Boolean = false

    /** About 3 s of a 64 Mb/s 4K remux, 40 s of a 5 Mb/s film. */
    const val TARGET_BUFFER_BYTES = 24 * 1024 * 1024
    private const val MIN_BUFFER_MS = 15_000
    private const val MAX_BUFFER_MS = 30_000
    private const val BUFFER_FOR_PLAYBACK_MS = 2_500
    private const val BUFFER_FOR_PLAYBACK_AFTER_REBUFFER_MS = 5_000
    private const val LATE_SAMPLE_DELAY_MS = 30_000L

    /**
     * The byte ceiling wins over the time targets
     * (prioritizeTimeOverSizeThresholds = false), so a high bitrate stream
     * stops loading at [TARGET_BUFFER_BYTES] whatever its duration.
     */
    fun loadControl(): DefaultLoadControl {
        Media3Bridge.emitEvent(
            mapOf(
                "event" to "loadControl",
                "targetBufferBytes" to TARGET_BUFFER_BYTES,
                "maxHeapBytes" to Runtime.getRuntime().maxMemory(),
                "lowRam" to true,
                "obmaxLightBox" to true,
            ),
        )
        Log.i(TAG, "loadControl targetBufferBytes=$TARGET_BUFFER_BYTES maxBufferMs=$MAX_BUFFER_MS")
        return DefaultLoadControl.Builder()
            .setTargetBufferBytes(TARGET_BUFFER_BYTES)
            .setBufferDurationsMs(
                MIN_BUFFER_MS,
                MAX_BUFFER_MS,
                BUFFER_FOR_PLAYBACK_MS,
                BUFFER_FOR_PLAYBACK_AFTER_REBUFFER_MS,
            )
            .setPrioritizeTimeOverSizeThresholds(false)
            .setBackBuffer(0, false)
            .build()
    }

    private val mainHandler by lazy { Handler(Looper.getMainLooper()) }

    /** Logs the first frame, then samples again once playback has settled. */
    fun onFirstFrame() {
        if (!enabled) return
        logMemory("first-frame")
        mainHandler.postDelayed({ logMemory("first-frame+30s") }, LATE_SAMPLE_DELAY_MS)
    }

    /**
     * One logcat line of where the memory sits at a playback [stage]
     * (`adb logcat -s ObMaxLightBox`). Read off the main thread, since the
     * PSS walk takes a few tens of milliseconds.
     */
    fun logMemory(stage: String) {
        if (!enabled) return
        Thread {
            runCatching {
                val runtime = Runtime.getRuntime()
                val javaUsed = runtime.totalMemory() - runtime.freeMemory()
                val info = Debug.MemoryInfo().also(Debug::getMemoryInfo)
                Log.i(
                    TAG,
                    "mem $stage: pss=${info.totalPss / 1024}MB" +
                        " swap=${info.getMemoryStat("summary.total-swap") ?: "?"}KB" +
                        " java=${javaUsed shr 20}MB" +
                        " nativeAlloc=${Debug.getNativeHeapAllocatedSize() shr 20}MB" +
                        " nativePss=${info.nativePss / 1024}MB" +
                        " graphics=${info.getMemoryStat("summary.graphics") ?: "?"}KB" +
                        " unknown=${info.getMemoryStat("summary.private-other") ?: "?"}KB",
                )
            }
        }.apply { name = "ObMaxMemLog" }.start()
    }
}
