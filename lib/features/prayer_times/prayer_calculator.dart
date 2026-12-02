// lib/features/prayer_times/prayer_calculator.dart
import 'dart:math' as math;
import 'prayer_settings.dart';

class DailyPrayerSchedule {
  final DateTime date;
  final DateTime? imsak;
  final DateTime subuh;
  final DateTime terbit;
  final DateTime? dhuha;
  final DateTime dzuhur;
  final DateTime ashar;
  final DateTime maghrib;
  final DateTime isya;
  final bool isFromKemenagApi;
  final String sourceLabel;

  const DailyPrayerSchedule({
    required this.date,
    this.imsak,
    required this.subuh,
    required this.terbit,
    this.dhuha,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
    required this.isFromKemenagApi,
    required this.sourceLabel,
  });

  DateTime get effectiveImsak =>
      imsak ?? subuh.subtract(const Duration(minutes: 10));

  DateTime get effectiveDhuha =>
      dhuha ?? terbit.add(const Duration(minutes: 20));

  List<({String key, String label, DateTime time})> get fivePrayers => [
        (key: 'subuh', label: 'Subuh', time: subuh),
        (key: 'dzuhur', label: 'Dzuhur', time: dzuhur),
        (key: 'ashar', label: 'Ashar', time: ashar),
        (key: 'maghrib', label: 'Maghrib', time: maghrib),
        (key: 'isya', label: 'Isya', time: isya),
      ];
}

class HijriDateInfo {
  final int day;
  final int month;
  final int year;
  final String? displayOverride;

  const HijriDateInfo({
    required this.day,
    required this.month,
    required this.year,
    this.displayOverride,
  });

  static const List<String> monthNamesId = [
    'Muharram',
    'Safar',
    'Rabiul Awal',
    'Rabiul Akhir',
    'Jumadil Awal',
    'Jumadil Akhir',
    'Rajab',
    "Sya'ban",
    'Ramadhan',
    'Syawal',
    'Zulkaidah',
    'Zulhijah',
  ];

  String get monthName =>
      (month >= 1 && month <= 12) ? monthNamesId[month - 1] : '';

  bool get isRamadhan => month == 9;

  String get formatted =>
      displayOverride ?? '$day $monthName $year H';
}

/// Konverter tanggal Masehi <-> Hijriah (algoritma tabular Kuwaiti) untuk
/// penentuan perkiraan awal & rentang Ramadhan secara 100% offline.
class HijriConverter {
  HijriConverter._();

  static HijriDateInfo fromGregorian(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final jd = _gregorianToJdn(d.year, d.month, d.day);
    var l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final j = (((10985 - l) / 5316).floor()) *
            (((50 * l) / 17719).floor()) +
        ((l / 5670).floor()) * (((43 * l) / 15238).floor());
    l = l -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final month = ((24 * l) / 709).floor();
    final day = l - ((709 * month) / 24).floor();
    final year = 30 * n + j - 30;
    return HijriDateInfo(day: day, month: month, year: year);
  }

  static DateTime hijriToGregorian(int hYear, int hMonth, int hDay) {
    final jd = ((11 * hYear + 3) / 30).floor() +
        354 * hYear +
        30 * hMonth -
        ((hMonth - 1) / 2).floor() +
        hDay +
        1948440 -
        385;
    return _jdnToGregorian(jd);
  }

  /// Tahun Hijriah Ramadhan terdekat (jika sudah lewat Ramadhan tahun ini,
  /// mengarah ke Ramadhan tahun Hijriah berikutnya).
  static int targetRamadhanHijriYear(DateTime now) {
    final h = fromGregorian(now);
    return h.month > 9 ? h.year + 1 : h.year;
  }

  static int _gregorianToJdn(int y, int m, int d) {
    final a = ((14 - m) / 12).floor();
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return d +
        ((153 * mm + 2) / 5).floor() +
        365 * yy +
        (yy / 4).floor() -
        (yy / 100).floor() +
        (yy / 400).floor() -
        32045;
  }

  static DateTime _jdnToGregorian(int jdn) {
    final a = jdn + 32044;
    final b = ((4 * a + 3) / 146097).floor();
    final c = a - ((146097 * b) / 4).floor();
    final d = ((4 * c + 3) / 1461).floor();
    final e = c - ((1461 * d) / 4).floor();
    final m = ((5 * e + 2) / 153).floor();
    final day = e - ((153 * m + 2) / 5).floor() + 1;
    final month = m + 3 - 12 * (m / 10).floor();
    final year = 100 * b + d - 4800 + (m / 10).floor();
    return DateTime(year, month, day);
  }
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
  final bool isCustom;
  final DateTime startTime;
  final DateTime nextBoundaryTime;
  final String nextBoundaryLabel;
  final bool isCustomNextBoundary;
  final Duration elapsed;
  final Duration remainingToBoundary;
  final double progress;

  const CurrentPrayerInfo({
    required this.key,
    required this.label,
    required this.isFardhuActive,
    this.isCustom = false,
    required this.startTime,
    required this.nextBoundaryTime,
    required this.nextBoundaryLabel,
    this.isCustomNextBoundary = false,
    required this.elapsed,
    required this.remainingToBoundary,
    required this.progress,
  });
}

class CustomPrayerEntry {
  final String id;
  final String label;
  final int hour;
  final int minute;

  const CustomPrayerEntry({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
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

    final subuhDt = toDateTime(fajrHours, ihtiyat + settings.subuhOffset);
    final terbitDt = toDateTime(sunriseHours, 0);

    return DailyPrayerSchedule(
      date: localDate,
      imsak: subuhDt.subtract(const Duration(minutes: 10)),
      subuh: subuhDt,
      terbit: terbitDt,
      dhuha: terbitDt.add(const Duration(minutes: 20)),
      dzuhur: toDateTime(dhuhrHours, ihtiyat + settings.dzuhurOffset),
      ashar: toDateTime(asrHours, ihtiyat + settings.asharOffset),
      maghrib: toDateTime(maghribHours, ihtiyat + settings.maghribOffset),
      isya: toDateTime(ishaHours, ihtiyat + settings.isyaOffset),
      isFromKemenagApi: false,
      sourceLabel: 'Perhitungan Lokal · ${settings.method.shortName} (Offline)',
    );
  }

  /// Menentukan waktu salat berikutnya dan durasi hitung mundurnya.
  /// Jika [customPrayers] diisi (mis. Shalat Malam / Dhuha), waktu tersebut
  /// ikut diperhitungkan dalam urutan waktu berikutnya.
  static NextPrayerInfo nextPrayer({
    required DateTime now,
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
    List<CustomPrayerEntry> customPrayers = const [],
  }) {
    if (customPrayers.isEmpty) {
      final todayList = today.fivePrayers;
      for (int i = 0; i < todayList.length; i++) {
        final item = todayList[i];
        if (item.time.isAfter(now)) {
          final prevTime = i == 0 ? today.date : todayList[i - 1].time;
          final totalSpan = item.time.difference(prevTime).inSeconds;
          final elapsed = now.difference(prevTime).inSeconds;
          final progress =
              totalSpan > 0 ? (elapsed / totalSpan).clamp(0.0, 1.0) : 0.0;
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
      final progress =
          totalSpan > 0 ? (elapsed / totalSpan).clamp(0.0, 1.0) : 0.0;
      return NextPrayerInfo(
        key: 'subuh',
        label: 'Subuh',
        targetTime: nextSubuh,
        remaining: nextSubuh.difference(now),
        progress: progress,
      );
    }

    final events = _buildTimeline(
      yesterday: DailyPrayerSchedule(
        date: today.date.subtract(const Duration(days: 1)),
        imsak: today.effectiveImsak.subtract(const Duration(days: 1)),
        subuh: today.subuh.subtract(const Duration(days: 1)),
        terbit: today.terbit.subtract(const Duration(days: 1)),
        dhuha: today.effectiveDhuha.subtract(const Duration(days: 1)),
        dzuhur: today.dzuhur.subtract(const Duration(days: 1)),
        ashar: today.ashar.subtract(const Duration(days: 1)),
        maghrib: today.maghrib.subtract(const Duration(days: 1)),
        isya: today.isya.subtract(const Duration(days: 1)),
        isFromKemenagApi: today.isFromKemenagApi,
        sourceLabel: today.sourceLabel,
      ),
      today: today,
      tomorrow: tomorrow,
      customPrayers: customPrayers,
      includeTerbit: false,
    );

    final nextIdx = events.indexWhere((e) => e.time.isAfter(now));
    final nextEvt = nextIdx >= 0 ? events[nextIdx] : events.last;
    final prevEvt = nextIdx > 0 ? events[nextIdx - 1] : events.first;
    final totalSpan = nextEvt.time.difference(prevEvt.time).inSeconds;
    final elapsed = now.difference(prevEvt.time).inSeconds;
    final progress =
        totalSpan > 0 ? (elapsed / totalSpan).clamp(0.0, 1.0) : 0.0;

    return NextPrayerInfo(
      key: nextEvt.key,
      label: nextEvt.label,
      targetTime: nextEvt.time,
      remaining: nextEvt.time.difference(now),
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
    List<CustomPrayerEntry> customPrayers = const [],
  }) {
    final events = _buildTimeline(
      yesterday: yesterday,
      today: today,
      tomorrow: tomorrow,
      customPrayers: customPrayers,
      includeTerbit: true,
    );

    int currentIdx = 0;
    for (int i = 0; i < events.length; i++) {
      if (!events[i].time.isAfter(now)) {
        currentIdx = i;
      } else {
        break;
      }
    }

    final curr = events[currentIdx];
    final next = currentIdx + 1 < events.length
        ? events[currentIdx + 1]
        : events[currentIdx];

    final totalSeconds = next.time.difference(curr.time).inSeconds;
    final elapsed = now.difference(curr.time);
    final remaining = next.time.difference(now);
    final progress = totalSeconds > 0
        ? (elapsed.inSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;

    return CurrentPrayerInfo(
      key: curr.key,
      label: curr.label,
      isFardhuActive: curr.isFardhu,
      isCustom: curr.isCustom,
      startTime: curr.time,
      nextBoundaryTime: next.time,
      nextBoundaryLabel: next.label,
      isCustomNextBoundary: next.isCustom,
      elapsed: elapsed.isNegative ? Duration.zero : elapsed,
      remainingToBoundary: remaining.isNegative ? Duration.zero : remaining,
      progress: progress,
    );
  }

  static List<
      ({
        String key,
        String label,
        DateTime time,
        bool isFardhu,
        bool isCustom,
      })> _buildTimeline({
    required DailyPrayerSchedule yesterday,
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
    required List<CustomPrayerEntry> customPrayers,
    required bool includeTerbit,
  }) {
    final list = <({
      String key,
      String label,
      DateTime time,
      bool isFardhu,
      bool isCustom,
    })>[];

    for (final sched in [yesterday, today, tomorrow]) {
      list.add((
        key: 'subuh',
        label: 'Subuh',
        time: sched.subuh,
        isFardhu: true,
        isCustom: false,
      ));
      if (includeTerbit) {
        list.add((
          key: 'dhuha',
          label: 'Dhuha',
          time: sched.terbit,
          isFardhu: false,
          isCustom: false,
        ));
      }
      list.add((
        key: 'dzuhur',
        label: 'Dzuhur',
        time: sched.dzuhur,
        isFardhu: true,
        isCustom: false,
      ));
      list.add((
        key: 'ashar',
        label: 'Ashar',
        time: sched.ashar,
        isFardhu: true,
        isCustom: false,
      ));
      list.add((
        key: 'maghrib',
        label: 'Maghrib',
        time: sched.maghrib,
        isFardhu: true,
        isCustom: false,
      ));
      list.add((
        key: 'isya',
        label: 'Isya',
        time: sched.isya,
        isFardhu: true,
        isCustom: false,
      ));

      for (final c in customPrayers) {
        list.add((
          key: c.id,
          label: c.label,
          time: DateTime(
            sched.date.year,
            sched.date.month,
            sched.date.day,
            c.hour,
            c.minute,
          ),
          isFardhu: false,
          isCustom: true,
        ));
      }
    }

    list.sort((a, b) => a.time.compareTo(b.time));
    return list;
  }

  /// Perkiraan awal waktu Dhuha (~20 menit setelah terbit matahari).
  static DateTime suggestedDhuhaTime(DailyPrayerSchedule schedule) =>
      schedule.effectiveDhuha;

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
