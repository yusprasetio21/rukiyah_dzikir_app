// lib/features/qibla/magnetic_declination.dart
import 'dart:io';
import 'package:flutter/services.dart';

/// Mengambil koreksi deklinasi magnetik (selisih Magnetic North vs True North)
/// menggunakan API bawaan Android `GeomagneticField` melalui MethodChannel.
class MagneticDeclination {
  MagneticDeclination._();

  static const MethodChannel _channel =
      MethodChannel('com.example.rukiyah_dzikir/native_sensors');

  /// Mengembalikan sudut deklinasi dalam derajat.
  /// Nilai positif berarti Magnetic North berada di timur True North.
  static Future<double> getDeclination({
    required double lat,
    required double lng,
    double altitude = 0.0,
  }) async {
    if (!Platform.isAndroid) return 0.0;
    try {
      final result = await _channel.invokeMethod<dynamic>('getDeclination', {
        'lat': lat,
        'lng': lng,
        'alt': altitude,
      });
      if (result is num) return result.toDouble();
    } catch (_) {}
    return 0.0;
  }
}
