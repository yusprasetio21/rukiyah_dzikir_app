package com.example.rukiyah_dzikir

import android.hardware.GeomagneticField
import android.location.Address
import android.location.Geocoder
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.rukiyah_dzikir/native_sensors"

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
    }

    private fun reverseGeocodeAsync(lat: Double, lng: Double, result: MethodChannel.Result) {
        if (!Geocoder.isPresent()) {
            result.success(null)
            return
        }
        val geocoder = Geocoder(this, Locale("id", "ID"))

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
