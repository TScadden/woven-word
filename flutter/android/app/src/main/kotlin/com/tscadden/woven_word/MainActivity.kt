package com.tscadden.woven_word

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingPermission: MethodChannel.Result? = null
    private var requestedHour = 8
    private var requestedMinute = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "abide/study_reminders").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "status" -> result.success(StudyReminder.status(this))
                    "disable" -> result.success(StudyReminder.disable(this))
                    "enable" -> {
                        val hour = call.argument<Int>("hour") ?: -1
                        val minute = call.argument<Int>("minute") ?: -1
                        if (hour !in 0..23 || minute !in 0..59) {
                            result.error("invalid_time", "Choose a valid study time.", null)
                        } else if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            if (pendingPermission != null) {
                                result.error("busy", "Notification request already open.", null)
                            } else {
                                pendingPermission = result
                                requestedHour = hour
                                requestedMinute = minute
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 109)
                            }
                        } else {
                            result.success(StudyReminder.enable(this, hour, minute))
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                pendingPermission = null
                result.error("reminder_failed", e.message, null)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        runCatching { StudyReminder.reschedule(this) }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 109) {
            val result = pendingPermission ?: return
            pendingPermission = null
            try {
                result.success(if (StudyReminder.allowed(this)) StudyReminder.enable(this, requestedHour, requestedMinute)
                    else StudyReminder.status(this))
            } catch (e: Exception) {
                result.error("reminder_failed", e.message, null)
            }
        }
    }
}
