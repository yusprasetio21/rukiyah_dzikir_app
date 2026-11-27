// lib/shared/location/location_service.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserLocation {
  final double lat;
  final double lng;
  final String label;
  final String countryCode;
  final String? kemenagCityId;
  final String? kemenagCityName;
  final bool isManual;

  const UserLocation({
    required this.lat,
    required this.lng,
    required this.label,
    this.countryCode = 'ID',
    this.kemenagCityId,
    this.kemenagCityName,
    this.isManual = false,
  });

  bool get isIndonesia => countryCode.toUpperCase() == 'ID';

  Map<String, dynamic> toMap() => {
        'lat': lat,
        'lng': lng,
        'label': label,
        'countryCode': countryCode,
        'kemenagCityId': kemenagCityId,
        'kemenagCityName': kemenagCityName,
        'isManual': isManual,
      };

  factory UserLocation.fromMap(Map<String, dynamic> m) => UserLocation(
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        label: m['label'] as String? ?? 'Jakarta Pusat',
        countryCode: m['countryCode'] as String? ?? 'ID',
        kemenagCityId: m['kemenagCityId'] as String?,
        kemenagCityName: m['kemenagCityName'] as String?,
        isManual: m['isManual'] as bool? ?? false,
      );

  UserLocation copyWith({
    double? lat,
    double? lng,
    String? label,
    String? countryCode,
    String? kemenagCityId,
    String? kemenagCityName,
    bool? isManual,
  }) =>
      UserLocation(
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        label: label ?? this.label,
        countryCode: countryCode ?? this.countryCode,
        kemenagCityId: kemenagCityId ?? this.kemenagCityId,
        kemenagCityName: kemenagCityName ?? this.kemenagCityName,
        isManual: isManual ?? this.isManual,
      );
}

enum LocationDetectStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  failed,
}

class LocationDetectResult {
  final LocationDetectStatus status;
  final UserLocation? location;
  final String? message;

  const LocationDetectResult({
    required this.status,
    this.location,
    this.message,
  });
}

/// Layanan lokasi offline-first: menyimpan lokasi terakhir di SharedPreferences,
/// mendeteksi GPS hanya saat diminta/diperlukan, serta mendukung pilihan kota
/// Kemenag dan input koordinat manual.
class LocationService {
  LocationService._();
  static final instance = LocationService._();

  static const String _kLocationKey = 'prayer_user_location_v1';
  static const MethodChannel _channel =
      MethodChannel('com.example.rukiyah_dzikir/native_sensors');

  static const UserLocation defaultLocation = UserLocation(
    lat: -6.2088,
    lng: 106.8456,
    label: 'Kota Jakarta',
    countryCode: 'ID',
    kemenagCityId: '1301',
    kemenagCityName: 'KOTA JAKARTA',
    isManual: false,
  );

  /// Daftar referensi kota besar Indonesia beserta koordinat & ID Kemenag
  /// sebagai fallback cepat saat geocoder offline.
  static const List<Map<String, dynamic>> fallbackMajorCities = [
    {'id': '1301', 'name': 'KOTA JAKARTA', 'label': 'DKI Jakarta', 'lat': -6.2088, 'lng': 106.8456},
    {'id': '1204', 'name': 'KAB. BOGOR', 'label': 'Kab. Bogor, Jawa Barat', 'lat': -6.4797, 'lng': 106.8249},
    {'id': '1222', 'name': 'KOTA BOGOR', 'label': 'Kota Bogor, Jawa Barat', 'lat': -6.5971, 'lng': 106.8060},
    {'id': '1219', 'name': 'KOTA BANDUNG', 'label': 'Kota Bandung, Jawa Barat', 'lat': -6.9175, 'lng': 107.6191},
    {'id': '1221', 'name': 'KOTA BEKASI', 'label': 'Kota Bekasi, Jawa Barat', 'lat': -6.2383, 'lng': 106.9756},
    {'id': '1225', 'name': 'KOTA DEPOK', 'label': 'Kota Depok, Jawa Barat', 'lat': -6.4025, 'lng': 106.7942},
    {'id': '1108', 'name': 'KOTA TANGERANG', 'label': 'Kota Tangerang, Banten', 'lat': -6.1783, 'lng': 106.6319},
    {'id': '1433', 'name': 'KOTA SEMARANG', 'label': 'Kota Semarang, Jawa Tengah', 'lat': -6.9667, 'lng': 110.4167},
    {'id': '1505', 'name': 'KOTA YOGYAKARTA', 'label': 'DI Yogyakarta', 'lat': -7.7956, 'lng': 110.3695},
    {'id': '1638', 'name': 'KOTA SURABAYA', 'label': 'Kota Surabaya, Jawa Timur', 'lat': -7.2575, 'lng': 112.7521},
    {'id': '1634', 'name': 'KOTA MALANG', 'label': 'Kota Malang, Jawa Timur', 'lat': -7.9666, 'lng': 112.6326},
    {'id': '0228', 'name': 'KOTA MEDAN', 'label': 'Kota Medan, Sumatera Utara', 'lat': 3.5952, 'lng': 98.6722},
    {'id': '0816', 'name': 'KOTA PALEMBANG', 'label': 'Kota Palembang, Sumsel', 'lat': -2.9761, 'lng': 104.7754},
    {'id': '2619', 'name': 'KOTA MAKASSAR', 'label': 'Kota Makassar, Sulsel', 'lat': -5.1477, 'lng': 119.4327},
    {'id': '2203', 'name': 'KOTA BALIKPAPAN', 'label': 'Kota Balikpapan, Kaltim', 'lat': -1.2379, 'lng': 116.8529},
    {'id': '0119', 'name': 'KOTA BANDA ACEH', 'label': 'Kota Banda Aceh, Aceh', 'lat': 5.5483, 'lng': 95.3238},
    {'id': '1709', 'name': 'KOTA DENPASAR', 'label': 'Kota Denpasar, Bali', 'lat': -8.6705, 'lng': 115.2126},
  ];

  Future<UserLocation> getSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLocationKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        return UserLocation.fromMap(json.decode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return defaultLocation;
  }

  Future<bool> hasSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLocationKey);
    return raw != null && raw.isNotEmpty;
  }

  Future<void> saveLocation(UserLocation loc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocationKey, json.encode(loc.toMap()));
  }

  /// Mendeteksi lokasi GPS sekali panggil, lalu melakukan reverse geocoding.
  Future<LocationDetectResult> detectCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationDetectResult(
          status: LocationDetectStatus.serviceDisabled,
          message: 'Layanan lokasi (GPS) belum aktif. Silakan aktifkan GPS atau pilih kota secara manual.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationDetectResult(
            status: LocationDetectStatus.permissionDenied,
            message: 'Izin lokasi ditolak. Anda dapat memilih kota atau memasukkan koordinat secara manual.',
          );
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationDetectResult(
          status: LocationDetectStatus.permissionDeniedForever,
          message: 'Izin lokasi diblokir permanen. Buka Pengaturan aplikasi atau pilih kota secara manual.',
        );
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        return const LocationDetectResult(
          status: LocationDetectStatus.failed,
          message: 'Gagal mendapatkan koordinat GPS saat ini. Silakan coba lagi atau pilih kota manual.',
        );
      }

      final loc = await buildLocationFromCoordinates(pos.latitude, pos.longitude);
      await saveLocation(loc);
      return LocationDetectResult(
        status: LocationDetectStatus.success,
        location: loc,
      );
    } catch (_) {
      return const LocationDetectResult(
        status: LocationDetectStatus.failed,
        message: 'Terjadi kendala saat membaca GPS. Gunakan pilihan kota manual.',
      );
    }
  }

  Future<UserLocation> buildLocationFromCoordinates(
    double lat,
    double lng, {
    bool isManual = false,
  }) async {
    String label = '${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}';
    String countryCode = _isLikelyInIndonesia(lat, lng) ? 'ID' : 'OTHER';
    String? subAdmin;
    String? adminArea;

    if (Platform.isAndroid) {
      try {
        final geo = await _channel.invokeMapMethod<String, dynamic>(
          'reverseGeocode',
          {'lat': lat, 'lng': lng},
        );
        if (geo != null) {
          final cc = geo['countryCode'] as String?;
          if (cc != null && cc.isNotEmpty) countryCode = cc;
          subAdmin = geo['subAdminArea'] as String?;
          final locality = geo['locality'] as String?;
          adminArea = geo['adminArea'] as String?;
          final bestCity = (subAdmin != null && subAdmin.isNotEmpty)
              ? subAdmin
              : (locality != null && locality.isNotEmpty ? locality : null);
          if (bestCity != null && adminArea != null && adminArea.isNotEmpty) {
            label = '$bestCity, $adminArea';
          } else if (bestCity != null) {
            label = bestCity;
          } else if (adminArea != null && adminArea.isNotEmpty) {
            label = adminArea;
          }
        }
      } catch (_) {}
    }

    String? nearestId;
    String? nearestName;
    if (countryCode.toUpperCase() == 'ID') {
      final nearest = _findNearestMajorCity(lat, lng);
      nearestId = nearest['id'] as String?;
      nearestName = nearest['name'] as String?;
      if (label.contains(',')) {
        // pertahankan label hasil geocoder
      } else if (nearest['label'] != null && subAdmin == null) {
        label = nearest['label'] as String;
      }
    }

    return UserLocation(
      lat: lat,
      lng: lng,
      label: label,
      countryCode: countryCode,
      kemenagCityId: nearestId,
      kemenagCityName: nearestName,
      isManual: isManual,
    );
  }

  static bool _isLikelyInIndonesia(double lat, double lng) {
    return lat >= -11.5 && lat <= 6.5 && lng >= 94.5 && lng <= 141.5;
  }

  static Map<String, dynamic> _findNearestMajorCity(double lat, double lng) {
    Map<String, dynamic> best = fallbackMajorCities.first;
    double bestDist = double.infinity;
    for (final c in fallbackMajorCities) {
      final dLat = lat - (c['lat'] as double);
      final dLng = lng - (c['lng'] as double);
      final dist = math.sqrt(dLat * dLat + dLng * dLng);
      if (dist < bestDist) {
        bestDist = dist;
        best = c;
      }
    }
    return best;
  }
}
