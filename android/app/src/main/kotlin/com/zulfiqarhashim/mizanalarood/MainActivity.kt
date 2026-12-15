package com.zulfiqarhashim.mizanalarood

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ObjectAnimator
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.os.SystemClock
import android.view.View
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 12 and later: the system splash fades out instead of
        // vanishing. It stays until Flutter's first frame, which main()
        // holds for a moment on a cold start. Before 12 the launch
        // background stays as it is.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splash ->
                ObjectAnimator.ofFloat(splash, View.ALPHA, 1f, 0f).apply {
                    duration = SPLASH_FADE_MS
                    addListener(
                        object : AnimatorListenerAdapter() {
                            override fun onAnimationEnd(animation: Animator) {
                                splash.remove()
                            }
                        },
                    )
                    start()
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The time since the process started, for the hold of the splash
        // (lib/core/startup/splash_hold.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mizan/startup")
            .setMethodCallHandler { call, result ->
                if (call.method == "processAge") {
                    result.success(
                        SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime(),
                    )
                } else {
                    result.notImplemented()
                }
            }
    }

    private companion object {
        const val SPLASH_FADE_MS = 250L
    }
}
