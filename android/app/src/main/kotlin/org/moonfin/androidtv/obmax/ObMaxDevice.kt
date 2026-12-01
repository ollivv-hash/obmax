package org.moonfin.androidtv.obmax

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.GLES20
import android.os.Build
import android.util.Log
import android.view.View
import android.view.ViewGroup
import io.flutter.embedding.android.FlutterImageView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.moonfin.androidtv.isTelevisionOrNull
import org.moonfin.nativevideo.ObMaxLightBox
import java.lang.ref.WeakReference

/**
 * OB Max "light box" detection: an Android TV box (leanback) that is short on
 * memory or carries a Vivante GPU. Only these get the light box settings
 * (Media3 buffer, trailers off, overlay fix); the Shield, phones, tablets and
 * desktops keep their behaviour.
 *
 * A light box is a TV and at least one of:
 * - ActivityManager.isLowRamDevice();
 * - total RAM of 2 GB or less;
 * - an OpenGL ES renderer whose name contains "Vivante".
 *
 * The result is computed once per process and logged once, with the model,
 * RAM, GPU and low-RAM flag only (`adb logcat -s ObMaxDevice`).
 *
 * Dart reads it on `obmax/device` (`info` -> map).
 */
object ObMaxDevice {
    private const val TAG = "ObMaxDevice"
    private const val CHANNEL = "obmax/device"
    private const val RAM_CEILING_BYTES = 2L * 1024 * 1024 * 1024

    data class Info(
        val tv: Boolean,
        val lowRam: Boolean,
        val totalMem: Long,
        val glRenderer: String?,
    ) {
        val vivante: Boolean get() = glRenderer?.contains("Vivante", ignoreCase = true) == true
        val lightBox: Boolean
            get() = tv && (lowRam || (totalMem in 1..RAM_CEILING_BYTES) || vivante)

        /** Vivante draws Flutter's hybrid composition image views upside down. */
        val flipOverlay: Boolean get() = lightBox && vivante
    }

    @Volatile
    private var cached: Info? = null

    fun info(context: Context): Info = cached ?: synchronized(this) {
        cached ?: detect(context.applicationContext).also {
            cached = it
            ObMaxLightBox.enabled = it.lightBox
            Log.i(
                TAG,
                "box légère=${if (it.lightBox) "oui" else "non"}" +
                    " (modèle=${Build.MANUFACTURER} ${Build.MODEL}, tv=${it.tv}," +
                    " RAM=${it.totalMem shr 20}Mo, lowRam=${it.lowRam}," +
                    " GPU=${it.glRenderer ?: "?"}, retournement overlay=${it.flipOverlay})",
            )
        }
    }

    fun register(engine: FlutterEngine, activity: Activity) {
        val info = info(activity)
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "info" -> result.success(
                    mapOf(
                        "lightBox" to info.lightBox,
                        "lowRam" to info.lowRam,
                        "totalMem" to info.totalMem,
                        "vivante" to info.vivante,
                    ),
                )
                else -> result.notImplemented()
            }
        }
        if (info.flipOverlay) OverlayFlip.install(activity)
    }

    private fun detect(context: Context): Info {
        val tv = isTelevisionOrNull(context) == true
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
        val lowRam = runCatching { am?.isLowRamDevice == true }.getOrDefault(false)
        val totalMem = runCatching {
            ActivityManager.MemoryInfo().also { am?.getMemoryInfo(it) }.totalMem
        }.getOrDefault(0L)
        // Only a TV can be a light box, so nothing else pays for the probe.
        val renderer = if (tv) runCatching { glRenderer() }.getOrNull() else null
        return Info(tv, lowRam, totalMem, renderer)
    }

    private fun glRenderer(): String? {
        val display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
        val version = IntArray(2)
        if (display == EGL14.EGL_NO_DISPLAY ||
            !EGL14.eglInitialize(display, version, 0, version, 1)
        ) {
            return null
        }
        val configs = arrayOfNulls<EGLConfig>(1)
        val count = IntArray(1)
        val attributes = intArrayOf(
            EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
            EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
            EGL14.EGL_NONE,
        )
        if (!EGL14.eglChooseConfig(display, attributes, 0, configs, 0, 1, count, 0) || count[0] == 0) {
            return null
        }
        val config = configs[0]
        val context = EGL14.eglCreateContext(
            display, config, EGL14.EGL_NO_CONTEXT,
            intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0,
        )
        if (context == EGL14.EGL_NO_CONTEXT) return null
        val surface = EGL14.eglCreatePbufferSurface(
            display, config,
            intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE), 0,
        )
        try {
            if (surface == EGL14.EGL_NO_SURFACE ||
                !EGL14.eglMakeCurrent(display, surface, surface, context)
            ) {
                return null
            }
            return GLES20.glGetString(GLES20.GL_RENDERER)
        } finally {
            // The display stays initialized: Flutter is about to use it.
            EGL14.eglMakeCurrent(
                display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT,
            )
            if (surface != EGL14.EGL_NO_SURFACE) EGL14.eglDestroySurface(display, surface)
            EGL14.eglDestroyContext(display, context)
        }
    }

    /**
     * Puts the Flutter UI back the right way up while a video plays.
     *
     * With a platform view on screen, hybrid composition draws Flutter into
     * ImageReader buffers shown by FlutterImageView (one for the background,
     * one per overlay such as the OSD). On the Vivante GC7000XS the GL render
     * lands in those buffers bottom-up, and FlutterImageView draws the raw
     * buffer, so the UI shows mirrored top to bottom while the video, a
     * SurfaceView composed by SurfaceFlinger, stays right. Each buffer is
     * flipped within itself, so each view is flipped back around its own
     * centre. Only FlutterImageView is touched: the video surface and the
     * normal FlutterSurfaceView path are left alone.
     */
    private object OverlayFlip {
        private var flutterView = WeakReference<FlutterView>(null)

        fun install(activity: Activity) {
            val decor = activity.window.decorView
            decor.viewTreeObserver.addOnGlobalLayoutListener { apply(decor) }
            Log.i(TAG, "retournement des FlutterImageView actif")
        }

        private fun apply(decor: View) {
            val host = flutterView.get()?.takeIf { it.isAttachedToWindow }
                ?: findFlutterView(decor)?.also { flutterView = WeakReference(it) }
                ?: return
            for (i in 0 until host.childCount) {
                val child = host.getChildAt(i)
                if (child is FlutterImageView && child.scaleY != -1f) child.scaleY = -1f
            }
        }

        private fun findFlutterView(view: View): FlutterView? {
            if (view is FlutterView) return view
            if (view !is ViewGroup) return null
            for (i in 0 until view.childCount) {
                findFlutterView(view.getChildAt(i))?.let { return it }
            }
            return null
        }
    }
}
