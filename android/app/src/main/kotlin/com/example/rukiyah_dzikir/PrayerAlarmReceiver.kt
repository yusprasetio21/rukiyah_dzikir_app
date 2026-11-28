package com.example.rukiyah_dzikir

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

class PrayerAlarmReceiver : BroadcastReceiver() {

    companion object {
        private const val CHANNEL_NOTIF_VIBRATE = "prayer_popup_notif_vibrate_v2"
        private const val CHANNEL_VIBRATE_ONLY = "prayer_popup_vibrate_only_v2"
        private const val CHANNEL_NOTIF_ONLY = "prayer_popup_notif_only_v2"

        fun triggerGentleVibration(context: Context) {
            try {
                val pattern = longArrayOf(0, 85, 95, 130)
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

        private fun acquireBriefWakeLock(context: Context) {
            try {
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
                @Suppress("DEPRECATION")
                val wl = pm.newWakeLock(
                    PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                    "rukiyah_dzikir:PrayerReminderWake",
                )
                wl.acquire(4_000L)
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
            alertMode: String = "notifAndVibrate",
        ) {
            val shouldVibrate = alertMode != "notifOnly"
            val shouldSound = alertMode != "vibrateOnly"

            if (shouldVibrate) {
                triggerGentleVibration(context)
            }

            acquireBriefWakeLock(context)

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = when (alertMode) {
                "vibrateOnly" -> CHANNEL_VIBRATE_ONLY
                "notifOnly" -> CHANNEL_NOTIF_ONLY
                else -> CHANNEL_NOTIF_VIBRATE
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channelName = when (alertMode) {
                    "vibrateOnly" -> "Pengingat Salat (Getar Saja)"
                    "notifOnly" -> "Pengingat Salat (Notif Saja)"
                    else -> "Pengingat Salat (Notif & Getar)"
                }
                val channel = NotificationChannel(
                    channelId,
                    channelName,
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Pop-up pengingat waktu salat & salat sunnah"
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    enableVibration(shouldVibrate)
                    if (shouldVibrate) {
                        vibrationPattern = longArrayOf(0, 85, 95, 130)
                    }
                    if (shouldSound) {
                        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        val attrs = AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                        setSound(uri, attrs)
                    } else {
                        setSound(null, null)
                    }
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
                Notification.Builder(context, channelId)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setContentIntent(popupPendingIntent)
                .setFullScreenIntent(popupPendingIntent, true)

            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                @Suppress("DEPRECATION")
                builder.setPriority(Notification.PRIORITY_MAX)
                if (shouldSound) {
                    @Suppress("DEPRECATION")
                    builder.setDefaults(
                        if (shouldVibrate) Notification.DEFAULT_SOUND or Notification.DEFAULT_VIBRATE
                        else Notification.DEFAULT_SOUND,
                    )
                }
            }

            nm.notify(notifId, builder.build())

            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            val km = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            val isScreenOff = pm != null && !pm.isInteractive
            val isLocked = km != null && km.isKeyguardLocked
            if (isScreenOff || isLocked) {
                try {
                    context.startActivity(popupIntent)
                } catch (_: Exception) {
                }
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getStringExtra("id") ?: "prayer_alarm"
        val title = intent.getStringExtra("title") ?: "Pengingat Salat"
        val body = intent.getStringExtra("body") ?: "Waktu salat sebentar lagi tiba, yuk bersiap"
        val prayerName = intent.getStringExtra("prayerName") ?: "Salat"
        val prayerTimeText = intent.getStringExtra("prayerTimeText") ?: ""
        val alertMode = intent.getStringExtra("alertMode") ?: "notifAndVibrate"
        val triggerAtMillis = intent.getLongExtra("triggerAtMillis", System.currentTimeMillis())

        showReminderNotificationAndPopup(
            context = context,
            id = id,
            title = title,
            body = body,
            prayerName = prayerName,
            prayerTimeText = prayerTimeText,
            alertMode = alertMode,
        )

        PrayerAlarmScheduler.scheduleNextDayFallback(
            context,
            PrayerAlarmScheduler.ScheduledAlarm(
                id = id,
                title = title,
                body = body,
                prayerName = prayerName,
                prayerTimeText = prayerTimeText,
                alertMode = alertMode,
                triggerAtMillis = triggerAtMillis,
            ),
        )
    }
}
