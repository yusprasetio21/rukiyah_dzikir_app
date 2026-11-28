package com.example.rukiyah_dzikir

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

class PrayerAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val CHANNEL_ID = "prayer_reminder_popup_v1"

        fun triggerGentleVibration(context: Context) {
            try {
                val pattern = longArrayOf(0, 75, 95, 115)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                    val vibrator = vm?.defaultVibrator
                    vibrator?.vibrate(VibrationEffect.createWaveform(pattern, -1))
                } else {
                    @Suppress("DEPRECATION")
                    val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator?.vibrate(VibrationEffect.createWaveform(pattern, -1))
                    } else {
                        @Suppress("DEPRECATION")
                        vibrator?.vibrate(pattern, -1)
                    }
                }
            } catch (_: Exception) {
            }
        }

        fun showReminderNotificationAndPopup(
            context: Context,
            id: String,
            title: String,
            body: String,
            prayerName: String,
            prayerTimeText: String,
        ) {
            triggerGentleVibration(context)

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Pengingat Waktu Salat",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Pop-up getar pengingat waktu salat & salat sunnah"
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }

            val popupIntent = Intent(context, PrayerPopupActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("title", title)
                putExtra("body", body)
                putExtra("prayerName", prayerName)
                putExtra("prayerTimeText", prayerTimeText)
            }

            val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            val notifId = (id.hashCode() and 0x7FFFFFFF).let { if (it == 0) 2001 else it }

            val popupPendingIntent = PendingIntent.getActivity(
                context,
                notifId,
                popupIntent,
                piFlags,
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setCategory(Notification.CATEGORY_REMINDER)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setContentIntent(popupPendingIntent)
                .setFullScreenIntent(popupPendingIntent, true)

            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                @Suppress("DEPRECATION")
                builder.setPriority(Notification.PRIORITY_MAX)
            }

            nm.notify(notifId, builder.build())
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getStringExtra("id") ?: "prayer_alarm"
        val title = intent.getStringExtra("title") ?: "Pengingat Salat"
        val body = intent.getStringExtra("body") ?: "Waktu salat sebentar lagi tiba, yuk bersiap"
        val prayerName = intent.getStringExtra("prayerName") ?: "Salat"
        val prayerTimeText = intent.getStringExtra("prayerTimeText") ?: ""
        val triggerAtMillis = intent.getLongExtra("triggerAtMillis", System.currentTimeMillis())

        showReminderNotificationAndPopup(
            context = context,
            id = id,
            title = title,
            body = body,
            prayerName = prayerName,
            prayerTimeText = prayerTimeText,
        )

        PrayerAlarmScheduler.scheduleNextDayFallback(
            context,
            PrayerAlarmScheduler.ScheduledAlarm(
                id = id,
                title = title,
                body = body,
                prayerName = prayerName,
                prayerTimeText = prayerTimeText,
                triggerAtMillis = triggerAtMillis,
            ),
        )
    }
}
