// lib/features/prayer_times/prayer_calculator.dart
import 'dart:math' as math;
import 'prayer_settings.dart';

class DailyPrayerSchedule {
  final DateTime date;
  final DateTime subuh;
  final DateTime terbit;
  final DateTime dzuhur;
  final DateTime ashar;
  final DateTime maghrib;
  final DateTime isya;
  final bool isFromKemenagApi;
  final String sourceLabel;

  const DailyPrayerSchedule({
    required this.date,
    required this.subuh,
    required this.terbit,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
    required this.isFromKemenagApi,
    required this.sourceLabel,
  });

  List<({String key, String label, DateTime time})> get fivePrayers => [
        (key: 'subuh', label: 'Subuh', time: subuh),
        (key: 'dzuhur', label: 'Dzuhur', time: dzuhur),
        (key: 'ashar', label: 'Ashar', time: ashar),
        (key: 'maghrib', label: 'Maghrib', time: maghrib),
        (key: 'isya', label: 'Isya', time: isya),
      ];
}

class NextPrayerInfo {
  final String key;
  final String label;
  final DateTime targetTime;
  final Duration remaining;
  final double progress;

  const NextPrayerInfo({
    required this.key,
    required this.label,
    required this.targetTime,
    required this.remaining,
    required this.progress,
  });
}

class CurrentPrayerInfo {
  final String key;
  final String label;
  final bool isFardhuActive;
  final DateTime startTime;
  final DateTime nextBoundaryTime;
  final String nextBoundaryLabel;
  final Duration elapsed;
  final Duration remainingToBoundary;
  final double progress;

  const CurrentPrayerInfo({
    required this.key,
    required this.label,
    required this.isFardhuActive,
    required this.startTime,
    required this.nextBoundaryTime,
    required this.nextBoundaryLabel,
    required this.elapsed,
    required this.remainingToBoundary,
    required this.progress,
  });
}

/// Kalkulator jadwal salat offline berbasis astronomi matahari (murni Dart).
/// Digunakan sebagai fallback bila cache Kemenag belum tersedia atau saat
/// pengguna berada di luar Indonesia / memilih mode perhitungan lokal.
class PrayerCalculator {
  PrayerCalculator._();

  static DailyPrayerSchedule calculate({
    required double lat,
    required double lng,
    required DateTime date,
    required PrayerSettings settings,
    double? timezoneHours,
  }) {
    final localDate = DateTime(date.year, date.month, date.day);
    final tz = timezoneHours ?? (date.timeZoneOffset.inMinutes / 60.0);
    final jd = _julianDate(localDate.year, localDate.month, localDate.day) -
        lng / (15.0 * 24.0);

    final (fajrAngle, ishaAngle, ishaMinutesAfterMaghrib, ihtiyat) =
        _methodParams(settings.method);

    final dhuhrHours = _computeMidDay(jd, tz, lng);
    final sunriseHours = _computeSunAngleTime(jd, tz, lng, lat, 0.833, ccw: true);
    final maghribHours = _computeSunAngleTime(jd, tz, lng, lat, 0.833, ccw: false);
    final fajrHours = _computeSunAngleTime(jd, tz, lng, lat, fajrAngle, ccw: true);
    final asrFactor = settings.madhab == AsrMadhab.hanafi ? 2.0 : 1.0;
    final asrHours = _computeAsrTime(jd, tz, lng, lat, asrFactor);

    final double ishaHours = ishaMinutesAfterMaghrib != null
        ? maghribHours + (ishaMinutesAfterMaghrib / 60.0)
        : _computeSunAngleTime(jd, tz, lng, lat, ishaAngle, ccw: false);

    DateTime toDateTime(double hours, int extraMinutes) {
      final totalMinutes = (hours * 60.0).round() + extraMinutes;
      return localDate.add(Duration(minutes: totalMinutes));
    }

    return DailyPrayerSchedule(
      date: localDate,
      subuh: toDateTime(fajrHours, ihtiyat + settings.subuhOffset),
      terbit: toDateTime(sunriseHours, 0),
      dzuhur: toDateTime(dhuhrHours, ihtiyat + settings.dzuhurOffset),
      ashar: toDateTime(asrHours, ihtiyat + settings.asharOffset),
      maghrib: toDateTime(maghribHours, ihtiyat + settings.maghribOffset),
      isya: toDateTime(ishaHours, ihtiyat + settings.isyaOffset),
      isFromKemenagApi: false,
      sourceLabel: 'Perhitungan Lokal · ${settings.method.shortName} (Offline)',
    );
  }

  /// Menentukan waktu salat berikutnya dan durasi hitung mundurnya.
  static NextPrayerInfo nextPrayer({
    required DateTime now,
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
  }) {
    final todayList = today.fivePrayers;
    for (int i = 0; i < todayList.length; i++) {
      final item = todayList[i];
      if (item.time.isAfter(now)) {
        final prevTime = i == 0
            ? today.date
            : todayList[i - 1].time;
        final totalSpan = item.time.difference(prevTime).inSeconds;
        final elapsed = now.difference(prevTime).inSeconds;
        final progress = totalSpan > 0 ? (elapsed / totalSpan).clamp(0.0, 1.0) : 0.0;
        return NextPrayerInfo(
          key: item.key,
          label: item.label,
          targetTime: item.time,
          remaining: item.time.difference(now),
          progress: progress,
        );
      }
    }

    // Setelah Isya -> menuju Subuh esok hari
    final prevIsya = today.isya;
    final nextSubuh = tomorrow.subuh;
    final totalSpan = nextSubuh.difference(prevIsya).inSeconds;
    final elapsed = now.difference(prevIsya).inSeconds;
    final progress = totalSpan > 0 ? (elapsed / totalSpan).clamp(0.0, 1.0) : 0.0;
    return NextPrayerInfo(
      key: 'subuh',
      label: 'Subuh',
      targetTime: nextSubuh,
      remaining: nextSubuh.difference(now),
      progress: progress,
    );
  }

  /// Menentukan waktu salat yang sedang berlangsung saat ini beserta selisih
  /// waktu yang sudah berlalu dan waktu tersisa menuju batas/salat berikutnya.
  static CurrentPrayerInfo currentPrayer({
    required DateTime now,
    required DailyPrayerSchedule yesterday,
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
  }) {
    CurrentPrayerInfo buildWindow({
      required String key,
      required String label,
      required bool isFardhuActive,
      required DateTime start,
      required DateTime end,
      required String nextBoundaryLabel,
    }) {
      final totalSeconds = end.difference(start).inSeconds;
      final elapsed = now.difference(start);
      final remaining = end.difference(now);
      final progress = totalSeconds > 0
          ? (elapsed.inSeconds / totalSeconds).clamp(0.0, 1.0)
          : 0.0;
      return CurrentPrayerInfo(
        key: key,
        label: label,
        isFardhuActive: isFardhuActive,
        startTime: start,
        nextBoundaryTime: end,
        nextBoundaryLabel: nextBoundaryLabel,
        elapsed: elapsed.isNegative ? Duration.zero : elapsed,
        remainingToBoundary: remaining.isNegative ? Duration.zero : remaining,
        progress: progress,
      );
    }

    if (now.isBefore(today.subuh)) {
      return buildWindow(
        key: 'isya',
        label: 'Isya',
        isFardhuActive: true,
        start: yesterday.isya,
        end: today.subuh,
        nextBoundaryLabel: 'Subuh',
      );
    }
    if (now.isBefore(today.terbit)) {
      return buildWindow(
        key: 'subuh',
        label: 'Subuh',
        isFardhuActive: true,
        start: today.subuh,
        end: today.terbit,
        nextBoundaryLabel: 'Terbit',
      );
    }
    if (now.isBefore(today.dzuhur)) {
      return buildWindow(
        key: 'dhuha',
        label: 'Dhuha',
        isFardhuActive: false,
        start: today.terbit,
        end: today.dzuhur,
        nextBoundaryLabel: 'Dzuhur',
      );
    }
    if (now.isBefore(today.ashar)) {
      return buildWindow(
        key: 'dzuhur',
        label: 'Dzuhur',
        isFardhuActive: true,
        start: today.dzuhur,
        end: today.ashar,
        nextBoundaryLabel: 'Ashar',
      );
    }
    if (now.isBefore(today.maghrib)) {
      return buildWindow(
        key: 'ashar',
        label: 'Ashar',
        isFardhuActive: true,
        start: today.ashar,
        end: today.maghrib,
        nextBoundaryLabel: 'Maghrib',
      );
    }
    if (now.isBefore(today.isya)) {
      return buildWindow(
        key: 'maghrib',
        label: 'Maghrib',
        isFardhuActive: true,
        start: today.maghrib,
        end: today.isya,
        nextBoundaryLabel: 'Isya',
      );
    }
    return buildWindow(
      key: 'isya',
      label: 'Isya',
      isFardhuActive: true,
      start: today.isya,
      end: tomorrow.subuh,
      nextBoundaryLabel: 'Subuh',
    );
  }

  /// Perkiraan awal waktu Dhuha (~20 menit setelah terbit matahari).
  static DateTime suggestedDhuhaTime(DailyPrayerSchedule schedule) =>
      schedule.terbit.add(const Duration(minutes: 20));

  /// Perkiraan awal sepertiga malam terakhir untuk Salat Malam / Tahajud.
  static DateTime suggestedTahajudTime(
    DailyPrayerSchedule eveningSchedule,
    DailyPrayerSchedule nextMorningSchedule,
  ) {
    final nightDuration =
        nextMorningSchedule.subuh.difference(eveningSchedule.maghrib);
    final twoThirdsSeconds = (nightDuration.inSeconds * 2) ~/ 3;
    return eveningSchedule.maghrib.add(Duration(seconds: twoThirdsSeconds));
  }

  static (double fajr, double isha, int? ishaMinutes, int ihtiyat) _methodParams(
      PrayerMethod method) {
    switch (method) {
      case PrayerMethod.kemenag:
        return (20.0, 18.0, null, 2);
      case PrayerMethod.mwl:
        return (18.0, 17.0, null, 0);
      case PrayerMethod.isna:
        return (15.0, 15.0, null, 0);
      case PrayerMethod.egypt:
        return (19.5, 17.5, null, 0);
      case PrayerMethod.ummAlQura:
        return (18.5, 0.0, 90, 0);
    }
  }

  static double _julianDate(int year, int month, int day) {
    int y = year;
    int m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;
  }

  static ({double decl, double eqTime}) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g));
    final e = 23.439 - 0.00000036 * d;

    final ra = _atan2(_cos(e) * _sin(l), _cos(l)) / 15.0;
    final eqTime = (q / 15.0) - _fixHour(ra);
    final decl = _asin(_sin(e) * _sin(l));
    return (decl: decl, eqTime: eqTime);
  }

  static double _computeMidDay(double jd, double tz, double lng) {
    final sun = _sunPosition(jd + 0.5);
    return _fixHour(12.0 - sun.eqTime) + tz - (lng / 15.0);
  }

  static double _computeSunAngleTime(
    double jd,
    double tz,
    double lng,
    double lat,
    double angle, {
    required bool ccw,
  }) {
    final sun = _sunPosition(jd + (ccw ? 0.25 : 0.75));
    final midDay = 12.0 - sun.eqTime + tz - (lng / 15.0);
    final cosVal = (-_sin(angle) - _sin(sun.decl) * _sin(lat)) /
        (_cos(sun.decl) * _cos(lat));
    final clamped = cosVal.clamp(-0.999999, 0.999999);
    final t = _acos(clamped) / 15.0;
    return midDay + (ccw ? -t : t);
  }

  static double _computeAsrTime(
    double jd,
    double tz,
    double lng,
    double lat,
    double factor,
  ) {
    final sun = _sunPosition(jd + 0.625);
    final midDay = 12.0 - sun.eqTime + tz - (lng / 15.0);
    final angle = -_acot(factor + _tan((lat - sun.decl).abs()));
    final cosVal = (-_sin(angle) - _sin(sun.decl) * _sin(lat)) /
        (_cos(sun.decl) * _cos(lat));
    final clamped = cosVal.clamp(-0.999999, 0.999999);
    final t = _acos(clamped) / 15.0;
    return midDay + t;
  }

  static double _degToRad(double d) => d * (math.pi / 180.0);
  static double _radToDeg(double r) => r * (180.0 / math.pi);
  static double _sin(double d) => math.sin(_degToRad(d));
  static double _cos(double d) => math.cos(_degToRad(d));
  static double _tan(double d) => math.tan(_degToRad(d));
  static double _asin(double x) => _radToDeg(math.asin(x));
  static double _acos(double x) => _radToDeg(math.acos(x));
  static double _atan2(double y, double x) => _radToDeg(math.atan2(y, x));
  static double _acot(double x) => _radToDeg(math.atan(1.0 / x));

  static double _fixAngle(double a) {
    final res = a % 360.0;
    return res < 0 ? res + 360.0 : res;
  }

  static double _fixHour(double a) {
    final res = a % 24.0;
    return res < 0 ? res + 24.0 : res;
  }
}
