package com.tscadden.woven_word

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** One explicitly opted-in, device-local reminder. No exact-alarm permission. */
object StudyReminder {
    private const val PREFS = "abide_study_reminder"
    private const val CHANNEL = "study_reminders"
    private const val ACTION = "com.tscadden.woven_word.STUDY_REMINDER"
    private const val ID = 109
    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private fun manager(c: Context) = c.getSystemService(NotificationManager::class.java)
    fun allowed(c: Context): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
        val m = manager(c)
        if (!m.areNotificationsEnabled()) return false
        return Build.VERSION.SDK_INT < 26 || m.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }
    fun status(c: Context): Map<String, Any> {
        val p = prefs(c)
        return mapOf("enabled" to p.getBoolean("enabled", false), "allowed" to allowed(c),
            "hour" to p.getInt("hour", 8), "minute" to p.getInt("minute", 0))
    }
    fun enable(c: Context, hour: Int, minute: Int): Map<String, Any> {
        require(hour in 0..23 && minute in 0..59)
        if (!allowed(c)) return status(c)
        prefs(c).edit().putBoolean("enabled", true).putInt("hour", hour).putInt("minute", minute).apply()
        reschedule(c)
        return status(c)
    }
    fun disable(c: Context): Map<String, Any> {
        prefs(c).edit().putBoolean("enabled", false).remove("scheduled").apply()
        c.getSystemService(AlarmManager::class.java).cancel(alarm(c, 0))
        manager(c).cancel(ID)
        return status(c)
    }
    private fun alarm(c: Context, epoch: Long): PendingIntent =
        PendingIntent.getBroadcast(c, ID, Intent(c, StudyReminderReceiver::class.java)
            .setAction(ACTION).putExtra("scheduled", epoch),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    private fun dayKey(epoch: Long): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(epoch))
    fun reschedule(c: Context) {
        val p = prefs(c)
        val alarms = c.getSystemService(AlarmManager::class.java)
        if (!p.getBoolean("enabled", false) || !allowed(c)) {
            alarms.cancel(alarm(c, 0))
            p.edit().remove("scheduled").apply()
            return
        }
        val now = System.currentTimeMillis()
        val next = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, p.getInt("hour", 8))
            set(Calendar.MINUTE, p.getInt("minute", 0))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (next.timeInMillis <= now || dayKey(next.timeInMillis) == p.getString("last_day", null)) {
            next.add(Calendar.DAY_OF_YEAR, 1)
            // Reapply wall-clock time after a DST gap on the previous day.
            next.set(Calendar.HOUR_OF_DAY, p.getInt("hour", 8))
            next.set(Calendar.MINUTE, p.getInt("minute", 0))
        }
        val epoch = next.timeInMillis
        p.edit().putLong("scheduled", epoch).apply()
        // Inexact by design: Android may defer it under battery restrictions.
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epoch, alarm(c, epoch))
    }
    fun receive(c: Context, intent: Intent) {
        if (intent.action != ACTION) {
            reschedule(c)
            return
        }
        val p = prefs(c)
        val expected = p.getLong("scheduled", -1)
        if (!p.getBoolean("enabled", false) || expected < 0 || expected != intent.getLongExtra("scheduled", -1)) return
        val today = dayKey(System.currentTimeMillis())
        val scheduledDay = dayKey(expected)
        if (allowed(c) && scheduledDay == today && System.currentTimeMillis() >= expected &&
            p.getString("last_day", null) != today) {
            // Generic text avoids exposing study notes or religious interests to the lock screen.
            val notificationManager = manager(c)
            if (Build.VERSION.SDK_INT >= 26) notificationManager.createNotificationChannel(
                NotificationChannel(CHANNEL, "Study reminders", NotificationManager.IMPORTANCE_DEFAULT))
            val launch = Intent(c, MainActivity::class.java)
                .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            val pending = PendingIntent.getActivity(c, ID, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, CHANNEL) else Notification.Builder(c)
            val notice = builder.setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle("Abide").setContentText("A moment for your daily study.")
                .setVisibility(Notification.VISIBILITY_PRIVATE).setAutoCancel(true).setContentIntent(pending).build()
            try {
                notificationManager.notify(ID, notice)
                p.edit().putString("last_day", today).apply()
            } catch (_: SecurityException) { /* Permission may have changed after the check. */ }
        }
        reschedule(c)
    }
}

class StudyReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = StudyReminder.receive(context, intent)
}
