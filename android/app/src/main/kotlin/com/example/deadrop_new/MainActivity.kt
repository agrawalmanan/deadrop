package com.example.deadrop_new

import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.telephony.SmsManager
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.deadrop.app/sos"
        private const val HOLD_DURATION = 5000L
    }

    private lateinit var methodChannel: MethodChannel
    private val handler = Handler(Looper.getMainLooper())
    private var isVolumeHeld = false

    private val triggerRunnable = Runnable {
        if (isVolumeHeld) {
            android.util.Log.d("DeadropSOS", "🚨 Volume held 5 seconds - triggering SOS!")

            val vibrator = getSystemService(Vibrator::class.java)
            vibrator?.vibrate(
                VibrationEffect.createOneShot(
                    500,
                    VibrationEffect.DEFAULT_AMPLITUDE
                )
            )
            methodChannel.invokeMethod("volumeSOS", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )

        // Handle method calls from Flutter
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "sendSMS" -> {
                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message")
                    if (phone != null && message != null) {
                        val success = sendSMS(phone, message)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGS", "Phone or message is null", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun sendSMS(phoneNumber: String, message: String): Boolean {
        return try {
            val smsManager = SmsManager.getDefault()
            // Split message if too long
            val parts = smsManager.divideMessage(message)
            smsManager.sendMultipartTextMessage(
                phoneNumber,
                null,
                parts,
                null,
                null
            )
            android.util.Log.d("DeadropSOS", "✅ SMS sent to $phoneNumber")
            true
        } catch (e: Exception) {
            android.util.Log.e("DeadropSOS", "❌ SMS failed: ${e.message}")
            false
        }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        android.util.Log.d("DeadropSOS",
            "🔑 Key event: ${event.keyCode} action: ${event.action}")

        if (event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN ||
            event.keyCode == KeyEvent.KEYCODE_VOLUME_UP
        ) {
            when (event.action) {
                KeyEvent.ACTION_DOWN -> {
                    android.util.Log.d("DeadropSOS",
                        "⬇️ Volume DOWN pressed, isHeld: $isVolumeHeld")
                    if (!isVolumeHeld) {
                        isVolumeHeld = true
                        handler.postDelayed(triggerRunnable, HOLD_DURATION)
                        android.util.Log.d("DeadropSOS",
                            "⏱️ Timer started for 5 seconds")
                    }
                    return true
                }

                KeyEvent.ACTION_UP -> {
                    android.util.Log.d("DeadropSOS", "⬆️ Volume UP released")
                    isVolumeHeld = false
                    handler.removeCallbacks(triggerRunnable)
                    return true
                }
            }
        }

        return super.dispatchKeyEvent(event)
    }
}