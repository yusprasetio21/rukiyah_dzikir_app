// lib/features/prayer_times/kemenag_prayer_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/location/location_service.dart';
import 'prayer_calculator.dart';
import 'prayer_settings.dart';

class KemenagCity {
  final String id;
  final String name;

  const KemenagCity({required this.id, required this.name});

  Map<String, dynamic> toMap() => {'id': id, 'lokasi': name};

  factory KemenagCity.fromMap(Map<String, dynamic> m) => KemenagCity(
        id: (m['id'] ?? '').toString(),
        name: (m['lokasi'] ?? m['name'] ?? '').toString(),
      );
}

class RamadhanImsakiyahDay {
  final int ramadhanDay;
  final DailyPrayerSchedule schedule;

  const RamadhanImsakiyahDay({
    required this.ramadhanDay,
    required this.schedule,
  });
}

/// Layanan jadwal salat & Imsakiyah Hybrid Offline-First:
/// 1. Data resmi Bimas Islam Kemenag (via api.myquran.com v2) diunduh 1× per
///    kota per bulan (sudah mencakup imsak, subuh, terbit, dhuha, dzuhur, ashar,
///    maghrib, dan isya), lalu disimpan di SharedPreferences.
/// 2. Pembukaan berikutnya di bulan & kota yang sama dibaca 100% OFFLINE tanpa
///    menyentuh jaringan.
/// 3. Jika cache belum ada dan tidak ada internet (atau berada di luar Indonesia),
///    otomatis fallback ke `PrayerCalculator` offline di perangkat.
class KemenagPrayerService {
  KemenagPrayerService._();
  static final instance = KemenagPrayerService._();

  static const String _kCitiesCacheKey = 'kemenag_cities_cache_v1';
  static const String _kMonthCachePrefix = 'kemenag_month_cache_v1_';
  static const String _kHijriCachePrefix = 'myquran_hijri_cache_v1_';

  final http.Client _client = http.Client();

  String monthCacheKey(String cityId, int year, int month) =>
      '$_kMonthCachePrefix${cityId}_${year}_${month.toString().padLeft(2, '0')}';

  /// Mengambil daftar Kabupaten/Kota Kemenag dari cache lokal (unduh sekali saja).
  Future<List<KemenagCity>> getCities({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (!forceRefresh) {
      final cachedRaw = prefs.getString(_kCitiesCacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          final list = json.decode(cachedRaw) as List;
          final cities = list
              .map((e) => KemenagCity.fromMap(e as Map<String, dynamic>))
              .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
              .toList();
          if (cities.isNotEmpty) return cities;
        } catch (_) {}
      }
    }

    try {
      final resp = await _client
          .get(Uri.parse('https://api.myquran.com/v2/sholat/kota/semua'))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as Map<String, dynamic>;
        if (body['status'] == true && body['data'] is List) {
          final data = body['data'] as List;
          await prefs.setString(_kCitiesCacheKey, json.encode(data));
          return data
              .map((e) => KemenagCity.fromMap(e as Map<String, dynamic>))
              .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
              .toList();
        }
      }
    } catch (_) {}

    // Fallback daftar kota besar bawaan jika offline pertama kali
    return LocationService.fallbackMajorCities
        .map((m) => KemenagCity(id: m['id'] as String, name: m['name'] as String))
        .toList();
  }

  /// Mencocokkan nama lokasi (mis. "Kabupaten Bogor, Jawa Barat") ke daftar kota Kemenag.
  KemenagCity? matchCityByName(String rawLocation, List<KemenagCity> cities) {
    if (cities.isEmpty || rawLocation.trim().isEmpty) return null;

    String norm(String s) => s
        .toUpperCase()
        .replaceAll('KABUPATEN ', 'KAB. ')
        .replaceAll('KOTA ADMINISTRASI ', 'KOTA ')
        .replaceAll('DKI JAKARTA', 'KOTA JAKARTA')
        .replaceAll('JAKARTA PUSAT', 'KOTA JAKARTA')
        .replaceAll('JAKARTA SELATAN', 'KOTA JAKARTA')
        .replaceAll('JAKARTA BARAT', 'KOTA JAKARTA')
        .replaceAll('JAKARTA TIMUR', 'KOTA JAKARTA')
        .replaceAll('JAKARTA UTARA', 'KOTA JAKARTA')
        .trim();

    final firstPart = norm(rawLocation.split(',').first);
    for (final c in cities) {
      if (norm(c.name) == firstPart) return c;
    }

    final strippedTarget = firstPart
        .replaceAll('KAB. ', '')
        .replaceAll('KOTA ', '')
        .trim();
    if (strippedTarget.isNotEmpty) {
      for (final c in cities) {
        final cn = norm(c.name);
        if (cn.contains(strippedTarget)) return c;
      }
    }
    return null;
  }

  /// Mengambil tanggal Hijriah hari ini dari API myQuran (cached harian) dengan
  /// fallback konversi Hijriah offline.
  Future<HijriDateInfo> getTodayHijriDate({DateTime? date}) async {
    final now = date ?? DateTime.now();
    final localDate = DateTime(now.year, now.month, now.day);
    final dateKey =
        '${localDate.year}-${localDate.month.toString().padLeft(2, '0')}-${localDate.day.toString().padLeft(2, '0')}';

    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedRaw = prefs.getString('$_kHijriCachePrefix$dateKey');
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final m = json.decode(cachedRaw) as Map<String, dynamic>;
        return HijriDateInfo(
          day: (m['day'] as num).toInt(),
          month: (m['month'] as num).toInt(),
          year: (m['year'] as num).toInt(),
          displayOverride: m['display'] as String?,
        );
      }

      final resp = await _client
          .get(Uri.parse('https://api.myquran.com/v2/cal/hijr/$dateKey?adj=-1'))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as Map<String, dynamic>;
        final data = body['data'];
        if (body['status'] == true && data is Map<String, dynamic>) {
          final numList = data['num'];
          final dateList = data['date'];
          if (numList is List && numList.length >= 7) {
            final hDay = (numList[4] as num).toInt();
            final hMonth = (numList[5] as num).toInt();
            final hYear = (numList[6] as num).toInt();
            final display = (dateList is List && dateList.length >= 2)
                ? dateList[1].toString()
                : null;
            await prefs.setString(
              '$_kHijriCachePrefix$dateKey',
              json.encode({
                'day': hDay,
                'month': hMonth,
                'year': hYear,
                'display': display,
              }),
            );
            return HijriDateInfo(
              day: hDay,
              month: hMonth,
              year: hYear,
              displayOverride: display,
            );
          }
        }
      }
    } catch (_) {}

    return HijriConverter.fromGregorian(localDate);
  }

  /// Mengambil jadwal salat harian: baca dari cache bulan Kemenag terlebih dulu,
  /// baru fetch 1 bulan penuh jika belum tersimpan, atau fallback kalkulator lokal.
  Future<DailyPrayerSchedule> getDailySchedule({
    required UserLocation location,
    required DateTime date,
    required PrayerSettings settings,
    bool forceRefresh = false,
  }) async {
    final localDate = DateTime(date.year, date.month, date.day);

    if (settings.preferKemenagApi && location.isIndonesia) {
      String? cityId = location.kemenagCityId;
      String cityLabel = location.kemenagCityName ?? location.label;

      if (cityId == null || cityId.isEmpty) {
        final cities = await getCities();
        final matched = matchCityByName(location.label, cities);
        if (matched != null) {
          cityId = matched.id;
          cityLabel = matched.name;
        }
      }

      if (cityId != null && cityId.isNotEmpty) {
        final monthData = await _getMonthlyCacheOrFetch(
          cityId: cityId,
          year: localDate.year,
          month: localDate.month,
          forceRefresh: forceRefresh,
        );
        if (monthData != null) {
          final parsed = _extractDayFromMonth(
            monthData: monthData,
            date: localDate,
            cityLabel: cityLabel,
            settings: settings,
          );
          if (parsed != null) return parsed;
        }
      }
    }

    return PrayerCalculator.calculate(
      lat: location.lat,
      lng: location.lng,
      date: localDate,
      settings: settings,
    );
  }

  /// Mengambil seluruh jadwal salat & imsakiyah untuk 1 bulan Masehi penuh.
  Future<List<DailyPrayerSchedule>> getMonthlySchedules({
    required UserLocation location,
    required int year,
    required int month,
    required PrayerSettings settings,
    bool forceRefresh = false,
  }) async {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    Map<String, dynamic>? monthData;
    String cityLabel = location.kemenagCityName ?? location.label;

    if (settings.preferKemenagApi && location.isIndonesia) {
      String? cityId = location.kemenagCityId;
      if (cityId == null || cityId.isEmpty) {
        final cities = await getCities();
        final matched = matchCityByName(location.label, cities);
        if (matched != null) {
          cityId = matched.id;
          cityLabel = matched.name;
        }
      }
      if (cityId != null && cityId.isNotEmpty) {
        monthData = await _getMonthlyCacheOrFetch(
          cityId: cityId,
          year: year,
          month: month,
          forceRefresh: forceRefresh,
        );
      }
    }

    final result = <DailyPrayerSchedule>[];
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      DailyPrayerSchedule? sched;
      if (monthData != null) {
        sched = _extractDayFromMonth(
          monthData: monthData,
          date: date,
          cityLabel: cityLabel,
          settings: settings,
        );
      }
      sched ??= PrayerCalculator.calculate(
        lat: location.lat,
        lng: location.lng,
        date: date,
        settings: settings,
      );
      result.add(sched);
    }
    return result;
  }

  /// Mengambil jadwal Imsakiyah Ramadhan (30 hari, 1–30 Ramadhan [hijriYear])
  /// terhubung ke endpoint bulanan myQuran Kemenag (atau fallback kalkulator lokal).
  Future<List<RamadhanImsakiyahDay>> getRamadhanImsakiyah({
    required UserLocation location,
    required PrayerSettings settings,
    required int hijriYear,
    bool forceRefresh = false,
  }) async {
    final startDate = HijriConverter.hijriToGregorian(hijriYear, 9, 1);
    final endDate = startDate.add(const Duration(days: 29));

    final month1 = await getMonthlySchedules(
      location: location,
      year: startDate.year,
      month: startDate.month,
      settings: settings,
      forceRefresh: forceRefresh,
    );

    List<DailyPrayerSchedule> combined = [...month1];
    if (endDate.year != startDate.year || endDate.month != startDate.month) {
      final month2 = await getMonthlySchedules(
        location: location,
        year: endDate.year,
        month: endDate.month,
        settings: settings,
        forceRefresh: forceRefresh,
      );
      combined.addAll(month2);
    }

    final byDate = <String, DailyPrayerSchedule>{};
    for (final s in combined) {
      final key =
          '${s.date.year}-${s.date.month.toString().padLeft(2, '0')}-${s.date.day.toString().padLeft(2, '0')}';
      byDate[key] = s;
    }

    final list = <RamadhanImsakiyahDay>[];
    for (int i = 0; i < 30; i++) {
      final d = startDate.add(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final sched = byDate[key] ??
          PrayerCalculator.calculate(
            lat: location.lat,
            lng: location.lng,
            date: d,
            settings: settings,
          );
      list.add(RamadhanImsakiyahDay(ramadhanDay: i + 1, schedule: sched));
    }
    return list;
  }

  Future<Map<String, dynamic>?> _getMonthlyCacheOrFetch({
    required String cityId,
    required int year,
    required int month,
    bool forceRefresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = monthCacheKey(cityId, year, month);

    if (!forceRefresh) {
      final cachedRaw = prefs.getString(key);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          return json.decode(cachedRaw) as Map<String, dynamic>;
        } catch (_) {}
      }
    }

    try {
      final mStr = month.toString().padLeft(2, '0');
      final url = Uri.parse(
        'https://api.myquran.com/v2/sholat/jadwal/$cityId/$year/$mStr',
      );
      final resp = await _client.get(url).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as Map<String, dynamic>;
        if (body['status'] == true && body['data'] is Map<String, dynamic>) {
          final data = body['data'] as Map<String, dynamic>;
          await prefs.setString(key, json.encode(data));
          return data;
        }
      }
    } catch (_) {}

    return null;
  }

  DailyPrayerSchedule? _extractDayFromMonth({
    required Map<String, dynamic> monthData,
    required DateTime date,
    required String cityLabel,
    required PrayerSettings settings,
  }) {
    final jadwal = monthData['jadwal'];
    if (jadwal is! List) return null;

    final targetDateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    Map<String, dynamic>? dayMap;
    for (final item in jadwal) {
      if (item is Map<String, dynamic> && item['date'] == targetDateStr) {
        dayMap = item;
        break;
      }
    }
    if (dayMap == null) return null;

    DateTime? parseHm(String? hm, int offsetMinutes) {
      if (hm == null) return null;
      final parts = hm.split(':');
      if (parts.length < 2) return null;
      final h = int.tryParse(parts[0].trim());
      final m = int.tryParse(parts[1].trim());
      if (h == null || m == null) return null;
      return DateTime(date.year, date.month, date.day, h, m)
          .add(Duration(minutes: offsetMinutes));
    }

    final subuh = parseHm(dayMap['subuh'] as String?, settings.subuhOffset);
    final imsak = parseHm(dayMap['imsak'] as String?, settings.subuhOffset) ??
        subuh?.subtract(const Duration(minutes: 10));
    final terbit = parseHm(dayMap['terbit'] as String?, 0);
    final dhuha = parseHm(dayMap['dhuha'] as String?, 0) ??
        terbit?.add(const Duration(minutes: 20));
    final dzuhur = parseHm(dayMap['dzuhur'] as String?, settings.dzuhurOffset);
    final ashar = parseHm(dayMap['ashar'] as String?, settings.asharOffset);
    final maghrib = parseHm(dayMap['maghrib'] as String?, settings.maghribOffset);
    final isya = parseHm(dayMap['isya'] as String?, settings.isyaOffset);

    if (subuh == null ||
        terbit == null ||
        dzuhur == null ||
        ashar == null ||
        maghrib == null ||
        isya == null) {
      return null;
    }

    final apiLocation = (monthData['lokasi'] as String?) ?? cityLabel;

    return DailyPrayerSchedule(
      date: date,
      imsak: imsak,
      subuh: subuh,
      terbit: terbit,
      dhuha: dhuha,
      dzuhur: dzuhur,
      ashar: ashar,
      maghrib: maghrib,
      isya: isya,
      isFromKemenagApi: true,
      sourceLabel: 'Data Kemenag · $apiLocation (Offline)',
    );
  }
}
