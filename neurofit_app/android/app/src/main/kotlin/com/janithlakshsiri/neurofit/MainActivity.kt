package com.janithlakshsiri.neurofit

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone
import android.app.PictureInPictureParams
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import android.util.Rational

class MainActivity: FlutterFragmentActivity() {
    private var videoChannel: MethodChannel? = null
    private fun pipSupported(): Boolean = Build.VERSION.SDK_INT >= 26 &&
        packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    override fun onPictureInPictureModeChanged(inPip: Boolean, config: Configuration) {
        super.onPictureInPictureModeChanged(inPip, config)
        videoChannel?.invokeMethod("pipChanged", inPip)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        videoChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "neurofit/video")
        videoChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "pipSupported" -> result.success(pipSupported())
                "enterPip" -> {
                    if (pipSupported() && Build.VERSION.SDK_INT >= 26) {
                        try {
                            result.success(enterPictureInPictureMode(PictureInPictureParams.Builder()
                                .setAspectRatio(Rational(16, 9)).build()))
                        } catch (error: Exception) { result.success(false) }
                    } else result.success(false)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "neurofit/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "timezone") result.success(TimeZone.getDefault().id)
                else result.notImplemented()
            }
    }
}
