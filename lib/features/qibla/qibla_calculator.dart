// lib/features/qibla/qibla_calculator.dart
import 'dart:math' as math;

/// Kalkulator arah kiblat berdasarkan geometri bola bumi (initial bearing)
/// menuju koordinat tetap Ka'bah di Masjidil Haram, Makkah.
class QiblaCalculator {
  QiblaCalculator._();

  static const double kaabaLat = 21.4225;
  static const double kaabaLng = 39.8262;
  static const double _earthRadiusKm = 6371.0;

  /// Menghitung azimut Kiblat (0°–360° searah jarum jam dari True North).
  static double calculateBearing(double lat, double lng) {
    final phi1 = _degToRad(lat);
    final phi2 = _degToRad(kaabaLat);
    final dLambda = _degToRad(kaabaLng - lng);

    final y = math.sin(dLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);

    final theta = math.atan2(y, x);
    return normalizeAngle(_radToDeg(theta));
  }

  /// Menghitung jarak permukaan bumi ke Ka'bah dalam kilometer (Haversine).
  static double distanceToKaabaKm(double lat, double lng) {
    final phi1 = _degToRad(lat);
    final phi2 = _degToRad(kaabaLat);
    final dPhi = _degToRad(kaabaLat - lat);
    final dLambda = _degToRad(kaabaLng - lng);

    final a = math.sin(dPhi / 2) * math.sin(dPhi / 2) +
        math.cos(phi1) *
            math.cos(phi2) *
            math.sin(dLambda / 2) *
            math.sin(dLambda / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Normalisasi sudut ke rentang [0, 360).
  static double normalizeAngle(double angle) {
    final res = angle % 360.0;
    return res < 0 ? res + 360.0 : res;
  }

  /// Mengonversi azimut menjadi nama arah mata angin 8 penjuru (Bahasa Indonesia).
  static String cardinalDirectionId(double bearing) {
    const dirs = [
      'Utara',
      'Timur Laut',
      'Timur',
      'Tenggara',
      'Selatan',
      'Barat Daya',
      'Barat',
      'Barat Laut',
    ];
    final idx = ((normalizeAngle(bearing) + 22.5) / 45.0).floor() % 8;
    return dirs[idx];
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
  static double _radToDeg(double rad) => rad * (180.0 / math.pi);
}
