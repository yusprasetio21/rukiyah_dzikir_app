package com.example.rukiyah_dzikir

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

object PrayerAlarmScheduler {
    private const val PREFS_NAME = "prayer_alarm_store"
    private const val KEY_ALARMS_JSON = "alarms_json"

    data class ScheduledAlarm(
        val id: String,
        val title: String,
        val body: String,
        val prayerName: String,
        val prayerTimeText: String,
        val alertMode: String,
        val soundType: String,
        val customSoundUri: String,
        val vibrateCount: Int,
        val vibrateDurationSec: Int,
        val triggerAtMillis: Long,
    ) {
        val requestCode: Int
            get() = (id.hashCode() and 0x7FFFFFFF).let { if (it == 0) 1001 else it }

        fun toJson(): JSONObject = JSONObject().apply {
            put("id", id)
            put("title", title)
            put("body", body)
            put("prayerName", prayerName)
            put("prayerTimeText", prayerTimeText)
            put("alertMode", alertMode)
            put("soundType", soundType)
            put("customSoundUri", customSoundUri)
            put("vibrateCount", vibrateCount)
            put("vibrateDurationSec", vibrateDurationSec)
            put("triggerAtMillis", triggerAtMillis)
        }

        companion object {
            fun fromJson(obj: JSONObject): ScheduledAlarm? {
                val id = obj.optString("id", "")
                if (id.isEmpty()) return null
                return ScheduledAlarm(
                    id = id,
                    title = obj.optString("title", "Pengingat Salat"),
                    body = obj.optString("body", ""),
                    prayerName = obj.optString("prayerName", "Salat"),
                    prayerTimeText = obj.optString("prayerTimeText", ""),
                    alertMode = obj.optString("alertMode", "notifAndVibrate"),
                    soundType = obj.optString("soundType", "defaultNotif"),
                    customSoundUri = obj.optString("customSoundUri", ""),
                    vibrateCount = obj.optInt("vibrateCount", 3).coerceIn(1, 10),
                    vibrateDurationSec = obj.optInt("vibrateDurationSec", 2).coerceIn(1, 10),
                    triggerAtMillis = obj.optLong("triggerAtMillis", 0L),
                )
            }
        }
    }

    fun syncAlarms(context: Context, rawAlarms: List<Map<String, Any?>>) {
        val existing = loadStoredAlarms(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (old in existing) {
            cancelAlarm(context, alarmManager, old)
        }

        val now = System.currentTimeMillis()
        val parsed = rawAlarms.mapNotNull { m ->
            val id = m["id"]?.toString() ?: return@mapNotNull null
            val triggerAt = (m["triggerAtMillis"] as? Number)?.toLong() ?: return@mapNotNull null
            if (triggerAt <= now) return@mapNotNull null
            ScheduledAlarm(
                id = id,
                title = m["title"]?.toString() ?: "Pengingat Salat",
                body = m["body"]?.toString() ?: "",
                prayerName = m["prayerName"]?.toString() ?: "Salat",
                prayerTimeText = m["prayerTimeText"]?.toString() ?: "",
                alertMode = m["alertMode"]?.toString() ?: "notifAndVibrate",
                soundType = m["soundType"]?.toString() ?: "defaultNotif",
                customSoundUri = m["customSoundUri"]?.toString() ?: "",
                vibrateCount = ((m["vibrateCount"] as? Number)?.toInt() ?: 3).coerceIn(1, 10),
                vibrateDurationSec = ((m["vibrateDurationSec"] as? Number)?.toInt() ?: 2).coerceIn(1, 10),
                triggerAtMillis = triggerAt,
            )
        }

        saveStoredAlarms(context, parsed)
        for (item in parsed) {
            scheduleExact(context, alarmManager, item)
        }
    }

    fun scheduleOneShotTestAlarm(
        context: Context,
        title: String,
        body: String,
        prayerName: String,
        prayerTimeText: String,
        alertMode: String,
        soundType: String,
        customSoundUri: String,
        vibrateCount: Int,
        vibrateDurationSec: Int,
        delaySeconds: Int,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val alarm = ScheduledAlarm(
            id = "prayer_bg_test",
            title = title,
            body = body,
            prayerName = prayerName,
            prayerTimeText = prayerTimeText,
            alertMode = alertMode,
            soundType = soundType,
            customSoundUri = customSoundUri,
            vibrateCount = vibrateCount.coerceIn(1, 10),
            vibrateDurationSec = vibrateDurationSec.coerceIn(1, 10),
            triggerAtMillis = System.currentTimeMillis() + (delaySeconds.coerceAtLeast(1) * 1000L),
        )
        scheduleExact(context, alarmManager, alarm)
    }

    fun rescheduleStoredAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val stored = loadStoredAlarms(context).filter { it.triggerAtMillis > now }
        saveStoredAlarms(context, stored)
        for (item in stored) {
            scheduleExact(context, alarmManager, item)
        }
    }

    fun scheduleNextDayFallback(context: Context, current: ScheduledAlarm) {
        if (current.id.endsWith("_test")) return
        val nextMillis = current.triggerAtMillis + 24L * 60L * 60L * 1000L
        val existing = loadStoredAlarms(context).toMutableList()
        val alreadyScheduled = existing.any {
            it.id == current.id && it.triggerAtMillis > System.currentTimeMillis() + 60_000L
        }
        if (alreadyScheduled) return

        val updated = current.copy(triggerAtMillis = nextMillis)
        existing.removeAll { it.id == current.id }
        existing.add(updated)
        saveStoredAlarms(context, existing)

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        scheduleExact(context, alarmManager, updated)
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
    }

    private fun scheduleExact(
        context: Context,
        alarmManager: AlarmManager,
        alarm: ScheduledAlarm,
    ) {
        val pendingIntent = buildReceiverPendingIntent(context, alarm)
        val showIntent = buildShowAppPendingIntent(context, alarm.requestCode)

        try {
            val canExact = canScheduleExactAlarms(context)
            if (canExact) {
                val clockInfo = AlarmManager.AlarmClockInfo(alarm.triggerAtMillis, showIntent)
                alarmManager.setAlarmClock(clockInfo, pendingIntent)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    alarm.triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    alarm.triggerAtMillis,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    alarm.triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, alarm.triggerAtMillis, pendingIntent)
            }
        }
    }

    private fun cancelAlarm(
        context: Context,
        alarmManager: AlarmManager,
        alarm: ScheduledAlarm,
    ) {
        val pi = buildReceiverPendingIntent(context, alarm)
        alarmManager.cancel(pi)
        pi.cancel()
    }

    private fun buildReceiverPendingIntent(
        context: Context,
        alarm: ScheduledAlarm,
    ): PendingIntent {
        val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
            `package` = context.packageName
            action = "com.example.rukiyah_dzikir.ACTION_PRAYER_ALARM_${alarm.id}"
            putExtra("id", alarm.id)
            putExtra("title", alarm.title)
            putExtra("body", alarm.body)
            putExtra("prayerName", alarm.prayerName)
            putExtra("prayerTimeText", alarm.prayerTimeText)
            putExtra("alertMode", alarm.alertMode)
            putExtra("soundType", alarm.soundType)
            putExtra("customSoundUri", alarm.customSoundUri)
            putExtra("vibrateCount", alarm.vibrateCount)
            putExtra("vibrateDurationSec", alarm.vibrateDurationSec)
            putExtra("triggerAtMillis", alarm.triggerAtMillis)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        return PendingIntent.getBroadcast(context, alarm.requestCode, intent, flags)
    }

    private fun buildShowAppPendingIntent(context: Context, reqCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        return PendingIntent.getActivity(context, reqCode + 50000, intent, flags)
    }

    private fun loadStoredAlarms(context: Context): List<ScheduledAlarm> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS_JSON, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            buildList {
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    ScheduledAlarm.fromJson(obj)?.let(::add)
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun saveStoredAlarms(context: Context, alarms: List<ScheduledAlarm>) {
        val arr = JSONArray()
        for (a in alarms) {
            arr.put(a.toJson())
        }
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_ALARMS_JSON, arr.toString())
            .apply()
    }
}
