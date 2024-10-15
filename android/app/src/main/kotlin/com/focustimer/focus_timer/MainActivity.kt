package com.focustimer.focus_timer

import android.content.Context
import android.os.PowerManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // While held, the screen turns off when the proximity sensor is covered (phone
    // face down), like during a call. The device stays awake meanwhile, so sensors
    // keep reporting. Dart acquires it only once the accelerometer says face down,
    // so covering the sensor by hand doesn't blank the screen.
    private var proximityLock: PowerManager.WakeLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "focus_timer/proximity")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "keepScreenOn" -> {
                        setKeepScreenOn(call.arguments as Boolean)
                        result.success(null)
                    }
                    "proximityLock" -> {
                        setProximityLock(call.arguments as Boolean)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun setKeepScreenOn(enable: Boolean) {
        if (enable) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    private fun setProximityLock(enable: Boolean) {
        if (enable) {
            if (proximityLock?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            proximityLock = pm.newWakeLock(
                PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK,
                "focus_timer:proximity",
            ).apply { acquire() }
        } else {
            proximityLock?.takeIf { it.isHeld }?.release()
            proximityLock = null
        }
    }

    override fun onDestroy() {
        setProximityLock(false)
        setKeepScreenOn(false)
        super.onDestroy()
    }
}
