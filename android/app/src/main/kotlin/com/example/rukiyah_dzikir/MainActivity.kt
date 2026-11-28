package com.example.rukiyah_dzikir

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.GeomagneticField
import android.location.Address
import android.location.Geocoder
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.rukiyah_dzikir/native_sensors"
    private val alarmChannelName = "com.example.rukiyah_dzikir/prayer_alarms"
    private var pendingNotifResult: MethodChannel.Result? = null
    private var pendingAudioPickResult: MethodChannel.Result? = null
    private var pendingRingtonePickResult: MethodChannel.Result? = null
    private val reqPostNotifications = 4102
    private val reqPickAudioFile = 4103
    private val reqPickRingtone = 4104

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeclination" -> {
                        val lat = (call.argument<Number>("lat") ?: 0.0).toFloat()
                        val lng = (call.argument<Number>("lng") ?: 0.0).toFloat()
                        val alt = (call.argument<Number>("alt") ?: 0.0).toFloat()
                        try {
                            val field = GeomagneticField(lat, lng, alt, System.currentTimeMillis())
                            result.success(field.declination.toDouble())
                        } catch (e: Exception) {
                            result.success(0.0)
                        }
                    }

                    "reverseGeocode" -> {
                        val lat = (call.argument<Number>("lat") ?: 0.0).toDouble()
                        val lng = (call.argument<Number>("lng") ?: 0.0).toDouble()
                        reverseGeocodeAsync(lat, lng, result)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, alarmChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "syncAlarms" -> {
                        @Suppress("UNCHECKED_CAST")
                        val alarms = call.argument<List<Map<String, Any?>>>("alarms") ?: emptyList()
                        PrayerAlarmScheduler.syncAlarms(applicationContext, alarms)
                        result.success(true)
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                result.success(true)
                            } else {
                                pendingNotifResult = result
                                requestPermissions(
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    reqPostNotifications,
                                )
                            }
                        } else {
                            result.success(true)
                        }
                    }

                    "canScheduleExactAlarms" -> {
                        result.success(PrayerAlarmScheduler.canScheduleExactAlarms(applicationContext))
                    }

                    "openExactAlarmSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "pickAudioFile" -> {
                        pendingAudioPickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                            addFlags(
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
                            )
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, reqPickAudioFile)
                        } catch (_: Exception) {
                            pendingAudioPickResult = null
                            result.success(null)
                        }
                    }

                    "pickSystemRingtone" -> {
                        pendingRingtonePickResult = result
                        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                            putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALL)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Pilih Nada Pengingat Salat")
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, reqPickRingtone)
                        } catch (_: Exception) {
                            pendingRingtonePickResult = null
                            result.success(null)
                        }
                    }

                    "previewSound" -> {
                        val soundType = call.argument<String>("soundType") ?: "defaultNotif"
                        val customSoundUri = call.argument<String>("customSoundUri") ?: ""
                        PrayerSoundPlayer.play(applicationContext, soundType, customSoundUri, 8_000L)
                        result.success(true)
                    }

                    "stopSoundPreview" -> {
                        PrayerSoundPlayer.stop()
                        result.success(true)
                    }

                    "triggerTestPopup" -> {
                        val title = call.argument<String>("title") ?: "Pengingat Salat"
                        val body = call.argument<String>("body") ?: "5 menit lagi waktu salat Maghrib, yuk bersiap"
                        val prayerName = call.argument<String>("prayerName") ?: "Maghrib"
                        val prayerTimeText = call.argument<String>("prayerTimeText") ?: ""
                        val alertMode = call.argument<String>("alertMode") ?: "notifAndVibrate"
                        val soundType = call.argument<String>("soundType") ?: "defaultNotif"
                        val customSoundUri = call.argument<String>("customSoundUri") ?: ""
                        val vibrateCount = (call.argument<Number>("vibrateCount") ?: 3).toInt()
                        val vibrateDurationSec = (call.argument<Number>("vibrateDurationSec") ?: 2).toInt()
                        val delaySeconds = (call.argument<Number>("delaySeconds") ?: 0).toInt()
                        if (delaySeconds > 0) {
                            PrayerAlarmScheduler.scheduleOneShotTestAlarm(
                                context = applicationContext,
                                title = title,
                                body = body,
                                prayerName = prayerName,
                                prayerTimeText = prayerTimeText,
                                alertMode = alertMode,
                                soundType = soundType,
                                customSoundUri = customSoundUri,
                                vibrateCount = vibrateCount,
                                vibrateDurationSec = vibrateDurationSec,
                                delaySeconds = delaySeconds,
                            )
                        } else {
                            PrayerAlarmReceiver.showReminderNotificationAndPopup(
                                context = applicationContext,
                                id = "prayer_test",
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
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == reqPickAudioFile) {
            val res = pendingAudioPickResult
            pendingAudioPickResult = null
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (uri != null) {
                try {
                    contentResolver.takePersistableUriPermission(
                        uri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION,
                    )
                } catch (_: Exception) {
                }
                val name = queryDisplayName(uri) ?: "Audio Pilihan"
                res?.success(mapOf("uri" to uri.toString(), "name" to name))
            } else {
                res?.success(null)
            }
            return
        }

        if (requestCode == reqPickRingtone) {
            val res = pendingRingtonePickResult
            pendingRingtonePickResult = null
            val uri: Uri? = if (resultCode == Activity.RESULT_OK) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    data?.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    data?.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                }
            } else {
                null
            }
            if (uri != null) {
                val ringtone = RingtoneManager.getRingtone(this, uri)
                val title = ringtone?.getTitle(this) ?: "Nada Sistem"
                res?.success(mapOf("uri" to uri.toString(), "name" to title))
            } else {
                res?.success(null)
            }
            return
        }

        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        if (idx >= 0) cursor.getString(idx) else null
                    } else {
                        null
                    }
                }
        } catch (_: Exception) {
            null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == reqPostNotifications) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifResult?.success(granted)
            pendingNotifResult = null
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun reverseGeocodeAsync(lat: Double, lng: Double, result: MethodChannel.Result) {
        if (!Geocoder.isPresent()) {
            result.success(null)
            return
        }
        val locale = Locale.Builder().setLanguage("id").setRegion("ID").build()
        val geocoder = Geocoder(this, locale)

        fun addressToMap(addr: Address?): Map<String, String?>? {
            if (addr == null) return null
            return mapOf(
                "locality" to addr.locality,
                "subAdminArea" to addr.subAdminArea,
                "adminArea" to addr.adminArea,
                "countryCode" to addr.countryCode,
                "countryName" to addr.countryName
            )
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            try {
                geocoder.getFromLocation(lat, lng, 1, object : Geocoder.GeocodeListener {
                    override fun onGeocode(addresses: MutableList<Address>) {
                        runOnUiThread {
                            result.success(addressToMap(addresses.firstOrNull()))
                        }
                    }

                    override fun onError(errorMessage: String?) {
                        runOnUiThread { result.success(null) }
                    }
                })
            } catch (e: Exception) {
                result.success(null)
            }
        } else {
            Thread {
                try {
                    @Suppress("DEPRECATION")
                    val list = geocoder.getFromLocation(lat, lng, 1)
                    val mapped = addressToMap(list?.firstOrNull())
                    runOnUiThread { result.success(mapped) }
                } catch (e: Exception) {
                    runOnUiThread { result.success(null) }
                }
            }.start()
        }
    }
}
