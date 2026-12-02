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
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

object PrayerSoundPlayer {
    private var mediaPlayer: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())
    private val stopRunnable = Runnable { stop() }

    fun play(context: Context, soundType: String, customSoundUri: String, maxMillis: Long = 0L) {
        stop()
        try {
            val mp = MediaPlayer()
            val attrs = AudioAttributes.Builder()
                .setUsage(
                    if (soundType == "systemAlarm") AudioAttributes.USAGE_ALARM
                    else AudioAttributes.USAGE_NOTIFICATION_EVENT,
                )
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            mp.setAudioAttributes(attrs)

            var prepared = false
            var effectiveMaxMillis = maxMillis
            when (soundType) {
                "taawwudz" -> {
                    val afd = context.assets.openFd("flutter_assets/assets/audio/taawwudz.mp3")
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                    mp.prepare()
                    prepared = true
                }

                "adzanMakkah" -> {
                    val afd = context.assets.openFd("flutter_assets/assets/audio/adzan_makkah.mp3")
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                    mp.prepare()
                    // Putar adzan sampai selesai penuh (OnCompletionListener), tanpa dipotong
                    effectiveMaxMillis = 0L
                    prepared = true
                }

                "adzanMadinah" -> {
                    val afd = context.assets.openFd("flutter_assets/assets/audio/adzan_madinah.mp3")
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                    mp.prepare()
                    effectiveMaxMillis = 0L
                    prepared = true
                }

                "adzanLebanon" -> {
                    val afd = context.assets.openFd("flutter_assets/assets/audio/adzan_lebanon.mp3")
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                    mp.prepare()
                    effectiveMaxMillis = 0L
                    prepared = true
                }

                "customFile" -> {
                    if (customSoundUri.isNotEmpty()) {
                        mp.setDataSource(context, Uri.parse(customSoundUri))
                        mp.prepare()
                        if (effectiveMaxMillis <= 0L) effectiveMaxMillis = 180_000L
                        prepared = true
                    }
                }

                "systemAlarm" -> {
                    val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    if (alarmUri != null) {
                        mp.setDataSource(context, alarmUri)
                        mp.prepare()
                        if (effectiveMaxMillis <= 0L) effectiveMaxMillis = 20_000L
                        prepared = true
                    }
                }

                else -> {
                    val notifUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    if (notifUri != null) {
                        mp.setDataSource(context, notifUri)
                        mp.prepare()
                        if (effectiveMaxMillis <= 0L) effectiveMaxMillis = 15_000L
                        prepared = true
                    }
                }
            }

            if (!prepared) {
                mp.release()
                return
            }

            mp.setOnCompletionListener { stop() }
            mp.setOnErrorListener { _, _, _ ->
                stop()
                true
            }
            mp.start()
            mediaPlayer = mp
            if (effectiveMaxMillis > 0L) {
                handler.postDelayed(stopRunnable, effectiveMaxMillis)
            }
        } catch (_: Exception) {
            stop()
            // Fallback ke nada notifikasi standar jika URI file custom tidak terbaca
            if (soundType == "customFile") {
                play(context, "defaultNotif", "", maxMillis)
            }
        }
    }

    fun stop() {
        handler.removeCallbacks(stopRunnable)
        try {
            mediaPlayer?.let { mp ->
                if (mp.isPlaying) mp.stop()
                mp.release()
            }
        } catch (_: Exception) {
        } finally {
            mediaPlayer = null
        }
    }
}

class PrayerAlarmReceiver : BroadcastReceiver() {

    companion object {
        private const val CHANNEL_NOTIF_VIBRATE = "prayer_popup_notif_vibrate_v3"
        private const val CHANNEL_VIBRATE_ONLY = "prayer_popup_vibrate_only_v3"
        private const val CHANNEL_NOTIF_ONLY = "prayer_popup_notif_only_v3"

        fun buildVibrationPattern(vibrateCount: Int, vibrateDurationSec: Int): LongArray {
            val count = vibrateCount.coerceIn(1, 10)
            val totalMs = (vibrateDurationSec.coerceIn(1, 10) * 1000L)
            if (count == 1) {
                return longArrayOf(0L, totalMs.coerceAtMost(2500L))
            }
            // Bagi total durasi menjadi N kali getar + N-1 jeda agar terasa jelas berbeda
            val gapMs = (totalMs * 0.35 / (count - 1)).toLong().coerceIn(80L, 450L)
            val activeTotal = (totalMs - gapMs * (count - 1)).coerceAtLeast(count * 120L)
            val pulseMs = (activeTotal / count).coerceIn(120L, 1200L)

            val list = ArrayList<Long>(count * 2)
            list.add(0L)
            for (i in 0 until count) {
                list.add(pulseMs)
                if (i < count - 1) {
                    list.add(gapMs)
                }
            }
            return list.toLongArray()
        }

        fun triggerMultiPulseVibration(
            context: Context,
            vibrateCount: Int,
            vibrateDurationSec: Int,
        ) {
            try {
                val pattern = buildVibrationPattern(vibrateCount, vibrateDurationSec)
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

        fun cancelVibration(context: Context) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                    vm?.defaultVibrator?.cancel()
                } else {
                    @Suppress("DEPRECATION")
                    val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                    vibrator?.cancel()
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
                wl.acquire(4_500L)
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
            soundType: String = "defaultNotif",
            customSoundUri: String = "",
            vibrateCount: Int = 3,
            vibrateDurationSec: Int = 2,
        ) {
            val shouldVibrate = alertMode != "notifOnly"
            val shouldSound = alertMode != "vibrateOnly"

            if (shouldVibrate) {
                triggerMultiPulseVibration(context, vibrateCount, vibrateDurationSec)
            }
            if (shouldSound) {
                PrayerSoundPlayer.play(context, soundType, customSoundUri)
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
                        vibrationPattern = buildVibrationPattern(vibrateCount, vibrateDurationSec)
                    }
                    // Suara diputar langsung oleh PrayerSoundPlayer agar mendukung nada kustom & Ta'awwudz
                    setSound(null, null)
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
        val soundType = intent.getStringExtra("soundType") ?: "defaultNotif"
        val customSoundUri = intent.getStringExtra("customSoundUri") ?: ""
        val vibrateCount = intent.getIntExtra("vibrateCount", 3)
        val vibrateDurationSec = intent.getIntExtra("vibrateDurationSec", 2)
        val triggerAtMillis = intent.getLongExtra("triggerAtMillis", System.currentTimeMillis())

        showReminderNotificationAndPopup(
            context = context,
            id = id,
            title = title,
            body = body,
            prayerName = prayerName,
            prayerTimeText = prayerTimeText,
            alertMode = alertMode,
            soundType = soundType,
            customSoundUri = customSoundUri,
            vibrateCount = vibrateCount,
            vibrateDurationSec = vibrateDurationSec,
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
                soundType = soundType,
                customSoundUri = customSoundUri,
                vibrateCount = vibrateCount,
                vibrateDurationSec = vibrateDurationSec,
                triggerAtMillis = triggerAtMillis,
            ),
        )
    }
}
