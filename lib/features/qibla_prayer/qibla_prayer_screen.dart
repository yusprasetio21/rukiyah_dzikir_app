// lib/features/qibla_prayer/qibla_prayer_screen.dart
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../shared/location/location_service.dart';
import '../prayer_times/kemenag_prayer_service.dart';
import '../prayer_times/prayer_calculator.dart';
import '../prayer_times/prayer_settings.dart';
import '../qibla/compass_service.dart';
import '../qibla/magnetic_declination.dart';
import '../qibla/qibla_calculator.dart';

class QiblaPrayerScreen extends StatefulWidget {
  final String themeStr;
  final bool enableSensors;

  const QiblaPrayerScreen({
    super.key,
    required this.themeStr,
    this.enableSensors = true,
  });

  @override
  State<QiblaPrayerScreen> createState() => _QiblaPrayerScreenState();
}

class _QiblaPrayerScreenState extends State<QiblaPrayerScreen>
    with WidgetsBindingObserver {
  final CompassService _compassService = CompassService();
  StreamSubscription<CompassReading>? _compassSub;
  CompassReading? _compassReading;
  bool _compassUnavailable = false;
  double _declination = 0.0;

  UserLocation _location = LocationService.defaultLocation;
  PrayerSettings _settings = const PrayerSettings();
  DailyPrayerSchedule? _todaySchedule;
  DailyPrayerSchedule? _tomorrowSchedule;
  bool _loadingSchedule = true;
  bool _detectingGps = false;
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  Timer? _sensorTimeoutTimer;

  ThemeColors get tc => ThemeColors(widget.themeStr);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAll();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final prevDay = _now.day;
      final now = DateTime.now();
      setState(() => _now = now);
      if (now.day != prevDay) {
        _loadSchedules();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enableSensors) return;
    if (state == AppLifecycleState.resumed) {
      _compassService.start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _compassService.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _sensorTimeoutTimer?.cancel();
    _compassSub?.cancel();
    _compassService.dispose();
    super.dispose();
  }

  Future<void> _initAll() async {
    final hasLoc = await LocationService.instance.hasSavedLocation();
    final savedLoc = await LocationService.instance.getSavedLocation();
    final settings = await PrayerSettings.load();
    if (!mounted) return;
    setState(() {
      _location = savedLoc;
      _settings = settings;
    });

    await _updateDeclination();
    await _loadSchedules();

    if (widget.enableSensors) {
      _startCompass();
    }

    // Jika belum pernah simpan lokasi, coba deteksi GPS sekali di awal secara non-blocking
    if (!hasLoc && widget.enableSensors) {
      _detectGps(silent: true);
    }
  }

  void _startCompass() {
    _compassSub?.cancel();
    _compassSub = _compassService.stream.listen((reading) {
      if (!mounted) return;
      setState(() {
        _compassReading = reading;
        _compassUnavailable = false;
      });
    });
    _compassService.start();

    _sensorTimeoutTimer?.cancel();
    _sensorTimeoutTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !_compassService.hasReceivedEvent) {
        setState(() => _compassUnavailable = true);
      }
    });
  }

  Future<void> _updateDeclination() async {
    final decl = await MagneticDeclination.getDeclination(
      lat: _location.lat,
      lng: _location.lng,
    );
    _compassService.updateDeclination(decl);
    if (mounted) {
      setState(() => _declination = decl);
    }
  }

  Future<void> _loadSchedules({bool forceRefresh = false}) async {
    if (mounted) setState(() => _loadingSchedule = true);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    // Resolve ID kota Kemenag sekali jika Indonesia & belum punya ID
    var loc = _location;
    if (_settings.preferKemenagApi &&
        loc.isIndonesia &&
        (loc.kemenagCityId == null || loc.kemenagCityId!.isEmpty)) {
      final cities = await KemenagPrayerService.instance.getCities();
      final matched =
          KemenagPrayerService.instance.matchCityByName(loc.label, cities);
      if (matched != null) {
        loc = loc.copyWith(
          kemenagCityId: matched.id,
          kemenagCityName: matched.name,
        );
        await LocationService.instance.saveLocation(loc);
        if (mounted) setState(() => _location = loc);
      }
    }

    final sToday = await KemenagPrayerService.instance.getDailySchedule(
      location: loc,
      date: today,
      settings: _settings,
      forceRefresh: forceRefresh,
    );
    final sTomorrow = await KemenagPrayerService.instance.getDailySchedule(
      location: loc,
      date: tomorrow,
      settings: _settings,
      forceRefresh: false,
    );

    if (!mounted) return;
    setState(() {
      _todaySchedule = sToday;
      _tomorrowSchedule = sTomorrow;
      _loadingSchedule = false;
    });
  }

  Future<void> _detectGps({bool silent = false}) async {
    if (_detectingGps) return;
    setState(() => _detectingGps = true);

    final res = await LocationService.instance.detectCurrentLocation();
    if (!mounted) return;

    if (res.status == LocationDetectStatus.success && res.location != null) {
      var loc = res.location!;
      if (loc.isIndonesia) {
        final cities = await KemenagPrayerService.instance.getCities();
        final matched =
            KemenagPrayerService.instance.matchCityByName(loc.label, cities);
        if (matched != null) {
          loc = loc.copyWith(
            kemenagCityId: matched.id,
            kemenagCityName: matched.name,
          );
          await LocationService.instance.saveLocation(loc);
        }
      }
      if (!mounted) return;
      setState(() {
        _location = loc;
        _detectingGps = false;
      });
      await _updateDeclination();
      await _loadSchedules();
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lokasi diperbarui: ${loc.label}'),
            backgroundColor: tc.primaryBg,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      setState(() => _detectingGps = false);
      if (!silent && res.message != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message!),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  String _formatDateId(DateTime d) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _formatHm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _formatCountdown(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final qiblaBearing =
        QiblaCalculator.calculateBearing(_location.lat, _location.lng);
    final cardinal = QiblaCalculator.cardinalDirectionId(qiblaBearing);
    final distanceKm =
        QiblaCalculator.distanceToKaabaKm(_location.lat, _location.lng);

    final nextPrayer = (_todaySchedule != null && _tomorrowSchedule != null)
        ? PrayerCalculator.nextPrayer(
            now: _now,
            today: _todaySchedule!,
            tomorrow: _tomorrowSchedule!,
          )
        : null;

    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          'Arah Kiblat & Jadwal Salat',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: _detectingGps
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.my_location_rounded, size: 20),
            tooltip: 'Deteksi GPS',
            onPressed: _detectingGps ? null : () => _detectGps(),
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded, size: 20),
            tooltip: 'Pengaturan Jadwal',
            onPressed: _showSettingsSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          // Sub-header Lokasi & Tanggal
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: tc.bg2,
              border: Border(bottom: BorderSide(color: tc.bd, width: 0.6)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _showLocationSheet,
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: tc.primary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _location.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: tc.tx1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: tc.tx3,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  _formatDateId(_now),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: tc.tx2,
                  ),
                ),
              ],
            ),
          ),

          // Konten utama 1 halaman
          Expanded(
            child: RefreshIndicator(
              color: tc.primary,
              onRefresh: () => _loadSchedules(forceRefresh: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  _buildQiblaCompactSection(
                    qiblaBearing: qiblaBearing,
                    cardinal: cardinal,
                    distanceKm: distanceKm,
                  ),
                  const SizedBox(height: 16),
                  _buildPrayerSection(nextPrayer),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BAGIAN ATAS: ARAH KIBLAT (KOMPAS RINGKAS ~124 DP)
  // ============================================================
  Widget _buildQiblaCompactSection({
    required double qiblaBearing,
    required String cardinal,
    required double distanceKm,
  }) {
    final heading = _compassReading?.trueHeading;
    final bool isAligned = heading != null &&
        (((heading - qiblaBearing + 540.0) % 360.0) - 180.0).abs() <= 4.0;

    final Color accentGold =
        tc.isDark ? const Color(0xFFE9C46A) : const Color(0xFFB78628);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: tc.bg2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isAligned
              ? tc.primary.withValues(alpha: 0.65)
              : tc.bd,
          width: isAligned ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Arah Kiblat',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tc.tx1,
                ),
              ),
              InkWell(
                onTap: () => _showTrueNorthInfoSheet(qiblaBearing, distanceKm),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'True North',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          color: tc.tx2,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.info_outline_rounded, size: 14, color: tc.primary),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Kompas ringkas ~124 dp (tidak mendominasi layar)
              SizedBox(
                width: 124,
                height: 124,
                child: CustomPaint(
                  painter: _QiblaCompassPainter(
                    trueHeading: heading ?? 0.0,
                    qiblaBearing: qiblaBearing,
                    hasCompass: heading != null,
                    isAligned: isAligned,
                    ringColor: tc.isDark
                        ? Colors.white.withValues(alpha: 0.22)
                        : tc.tx3.withValues(alpha: 0.35),
                    tickColor: tc.isDark
                        ? Colors.white.withValues(alpha: 0.35)
                        : tc.tx3.withValues(alpha: 0.45),
                    labelColor: tc.tx2,
                    needleQiblaColor: isAligned ? tc.primary : accentGold,
                    needleTailColor: tc.isDark
                        ? Colors.white.withValues(alpha: 0.35)
                        : tc.tx3.withValues(alpha: 0.40),
                    centerBgColor: tc.bg1,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${qiblaBearing.toStringAsFixed(1)}°',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: accentGold,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$cardinal · Arah Ka\'bah',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: tc.tx1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jarak ${distanceKm.round()} km ke Makkah',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: tc.tx3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildCompassStatusChip(isAligned, heading),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompassStatusChip(bool isAligned, double? heading) {
    if (_compassUnavailable || (heading == null && !widget.enableSensors)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: tc.bg3,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: tc.bd),
        ),
        child: Text(
          'Sensor kompas tidak aktif · Ikuti derajat',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: tc.tx2),
        ),
      );
    }

    if (heading == null) {
      return Text(
        'Mengaktifkan sensor kompas...',
        style: TextStyle(fontFamily: 'Poppins', fontSize: 10.5, color: tc.tx3),
      );
    }

    if (_compassReading?.needsCalibration == true) {
      return InkWell(
        onTap: () => _showTrueNorthInfoSheet(
          QiblaCalculator.calculateBearing(_location.lat, _location.lng),
          QiblaCalculator.distanceToKaabaKm(_location.lat, _location.lng),
        ),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFB74D).withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: const Color(0xFFFFB74D).withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sync_problem_rounded,
                  size: 13, color: Color(0xFFD97706)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Perlu kalibrasi (gerak angka 8)',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: tc.isDark
                        ? const Color(0xFFFFCC80)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (isAligned ? tc.primary : tc.tx3).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAligned ? Icons.check_circle_rounded : Icons.explore_rounded,
            size: 13,
            color: isAligned ? tc.primary : tc.tx2,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              isAligned
                  ? 'Sudah mengarah ke Kiblat'
                  : 'Sensor aktif · ${heading.round()}° U',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.5,
                fontWeight: isAligned ? FontWeight.w600 : FontWeight.w500,
                color: isAligned ? tc.primary : tc.tx2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BAGIAN BAWAH: JADWAL SALAT (DOMINAN & WAKTU TERDEKAT BESAR)
  // ============================================================
  Widget _buildPrayerSection(NextPrayerInfo? next) {
    if (_loadingSchedule && _todaySchedule == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: tc.bg2,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tc.bd),
        ),
        child: Center(
          child: CircularProgressIndicator(color: tc.primary),
        ),
      );
    }

    final schedule = _todaySchedule;
    if (schedule == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Jadwal Salat',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: tc.tx1,
              ),
            ),
            Text(
              'Hari ini',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: tc.tx3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // KARTU BESAR: MENUJU WAKTU BERIKUTNYA
        if (next != null)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: tc.isDark
                    ? [
                        const Color(0xFF153B2E),
                        const Color(0xFF102820),
                      ]
                    : [
                        tc.gl,
                        tc.bg2,
                      ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: tc.primary.withValues(alpha: tc.isDark ? 0.42 : 0.28),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'MENUJU WAKTU BERIKUTNYA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: tc.tx2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tc.primaryBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${next.label} · ${_formatHm(next.targetTime)}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _formatCountdown(next.remaining),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: tc.isDark ? Colors.white : tc.tx1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Menuju waktu ${next.label}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    color: tc.tx2,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: next.progress,
                    minHeight: 5,
                    backgroundColor: tc.isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : tc.primary.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 12),

        // DAFTAR 5 WAKTU SALAT
        Container(
          decoration: BoxDecoration(
            color: tc.bg2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tc.bd),
          ),
          child: Column(
            children: [
              ...schedule.fivePrayers.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final isNext = next != null &&
                    next.key == item.key &&
                    next.targetTime.day == schedule.date.day;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: isNext
                        ? tc.primary.withValues(alpha: tc.isDark ? 0.14 : 0.10)
                        : Colors.transparent,
                    borderRadius: idx == 0
                        ? const BorderRadius.vertical(top: Radius.circular(15))
                        : idx == 4
                            ? const BorderRadius.vertical(
                                bottom: Radius.circular(15))
                            : null,
                    border: idx < 4
                        ? Border(bottom: BorderSide(color: tc.bd, width: 0.5))
                        : null,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _iconForPrayer(item.key),
                        size: 19,
                        color: isNext ? tc.primary : tc.tx3,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              item.label,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight:
                                    isNext ? FontWeight.w700 : FontWeight.w500,
                                color: isNext ? tc.primary : tc.tx1,
                              ),
                            ),
                            if (isNext) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tc.primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Berikutnya',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: tc.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        _formatHm(item.time),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight:
                              isNext ? FontWeight.w700 : FontWeight.w600,
                          color: isNext ? tc.primary : tc.tx1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 10),
        // Keterangan transparan sumber data & waktu Terbit
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${schedule.sourceLabel} · Terbit ${_formatHm(schedule.terbit)}',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: tc.tx3,
                ),
              ),
            ),
            InkWell(
              onTap: () => _loadSchedules(forceRefresh: true),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, size: 14, color: tc.primary),
                    const SizedBox(width: 3),
                    Text(
                      'Perbarui',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: tc.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  IconData _iconForPrayer(String key) {
    switch (key) {
      case 'subuh':
        return Icons.nights_stay_outlined;
      case 'dzuhur':
        return Icons.wb_sunny_outlined;
      case 'ashar':
        return Icons.wb_sunny_rounded;
      case 'maghrib':
        return Icons.wb_twilight_rounded;
      case 'isya':
        return Icons.dark_mode_outlined;
      default:
        return Icons.access_time_rounded;
    }
  }

  // ============================================================
  // MODAL INFO TRUE NORTH & KALIBRASI
  // ============================================================
  void _showTrueNorthInfoSheet(double qiblaBearing, double distanceKm) {
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.explore_outlined, color: tc.primary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Tentang True North & Kalibrasi',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: tc.tx1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _infoRow(
                'True North vs Magnetic North',
                'Arah Kiblat (${qiblaBearing.toStringAsFixed(1)}°) dihitung terhadap True North (kutub utara geografis). Sensor kompas HP membaca kutub magnet bumi; selisihnya (deklinasi magnetik di lokasi ini: ${_declination >= 0 ? '+' : ''}${_declination.toStringAsFixed(1)}°) telah dikoreksi otomatis.',
              ),
              const SizedBox(height: 10),
              _infoRow(
                'Cara Kalibrasi Sensor',
                'Jauhkan HP dari benda logam/magnet (casing magnetik, meja besi). Pegang HP mendatar lalu gerakkan membentuk pola angka 8 beberapa kali sampai indikator sensor kembali stabil.',
              ),
              const SizedBox(height: 10),
              _infoRow(
                'Koordinat Lokasi & Ka\'bah',
                'Lokasi Anda: ${_location.lat.toStringAsFixed(4)}, ${_location.lng.toStringAsFixed(4)} (${distanceKm.round()} km dari Ka\'bah).',
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: tc.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          body,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            height: 1.5,
            color: tc.tx2,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // MODAL PILIH LOKASI (GPS / KOTA KEMENAG / KOORDINAT MANUAL)
  // ============================================================
  void _showLocationSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _LocationPickerSheet(
        tc: tc,
        currentLocation: _location,
        onSelectGps: () async {
          Navigator.pop(ctx);
          await _detectGps();
        },
        onSelectCity: (city) async {
          Navigator.pop(ctx);
          final major = LocationService.fallbackMajorCities.firstWhere(
            (m) => m['id'] == city.id,
            orElse: () => <String, dynamic>{},
          );
          final newLoc = _location.copyWith(
            label: city.name,
            countryCode: 'ID',
            kemenagCityId: city.id,
            kemenagCityName: city.name,
            lat: major['lat'] as double? ?? _location.lat,
            lng: major['lng'] as double? ?? _location.lng,
            isManual: true,
          );
          await LocationService.instance.saveLocation(newLoc);
          if (!mounted) return;
          setState(() => _location = newLoc);
          await _updateDeclination();
          await _loadSchedules();
        },
        onManualCoords: (lat, lng, label) async {
          Navigator.pop(ctx);
          var newLoc = await LocationService.instance
              .buildLocationFromCoordinates(lat, lng, isManual: true);
          if (label.isNotEmpty) {
            newLoc = newLoc.copyWith(label: label);
          }
          await LocationService.instance.saveLocation(newLoc);
          if (!mounted) return;
          setState(() => _location = newLoc);
          await _updateDeclination();
          await _loadSchedules();
        },
      ),
    );
  }

  // ============================================================
  // MODAL PENGATURAN METODE & KOREKSI MENIT
  // ============================================================
  void _showSettingsSheet() {
    var draft = _settings;
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengaturan Jadwal Salat',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: tc.tx1,
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: tc.primary,
                  title: Text(
                    'Utamakan Data Kemenag RI',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: tc.tx1,
                    ),
                  ),
                  subtitle: Text(
                    'Unduh 1× per bulan untuk cache offline, fallback otomatis ke hitungan lokal bila tidak ada internet.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      color: tc.tx3,
                    ),
                  ),
                  value: draft.preferKemenagApi,
                  onChanged: (v) {
                    setModalState(() {
                      draft = draft.copyWith(preferKemenagApi: v);
                    });
                  },
                ),
                Divider(color: tc.bd),
                const SizedBox(height: 6),
                Text(
                  'Metode Perhitungan Lokal (Fallback)',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tc.tx2,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<PrayerMethod>(
                  initialValue: draft.method,
                  dropdownColor: tc.bg2,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: tc.tx1,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: tc.bg2,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: tc.bd),
                    ),
                  ),
                  items: PrayerMethod.values
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(m.label),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setModalState(() => draft = draft.copyWith(method: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Mazhab Waktu Ashar',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tc.tx2,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text("Syafi'i / Jumhur"),
                        selected: draft.madhab == AsrMadhab.shafi,
                        selectedColor: tc.primary.withValues(alpha: 0.2),
                        onSelected: (_) => setModalState(
                          () => draft = draft.copyWith(madhab: AsrMadhab.shafi),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Hanafi'),
                        selected: draft.madhab == AsrMadhab.hanafi,
                        selectedColor: tc.primary.withValues(alpha: 0.2),
                        onSelected: (_) => setModalState(
                          () => draft = draft.copyWith(madhab: AsrMadhab.hanafi),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Koreksi Manual Menit',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tc.tx2,
                  ),
                ),
                const SizedBox(height: 6),
                _offsetRow('Subuh', draft.subuhOffset, (val) {
                  setModalState(() => draft = draft.copyWith(subuhOffset: val));
                }),
                _offsetRow('Dzuhur', draft.dzuhurOffset, (val) {
                  setModalState(() => draft = draft.copyWith(dzuhurOffset: val));
                }),
                _offsetRow('Ashar', draft.asharOffset, (val) {
                  setModalState(() => draft = draft.copyWith(asharOffset: val));
                }),
                _offsetRow('Maghrib', draft.maghribOffset, (val) {
                  setModalState(() => draft = draft.copyWith(maghribOffset: val));
                }),
                _offsetRow('Isya', draft.isyaOffset, (val) {
                  setModalState(() => draft = draft.copyWith(isyaOffset: val));
                }),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tc.primaryBg,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await draft.save();
                      if (!mounted) return;
                      setState(() => _settings = draft);
                      await _loadSchedules();
                    },
                    child: const Text(
                      'Simpan Pengaturan',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _offsetRow(String label, int val, void Function(int) onChange) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: tc.tx1,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.remove_circle_outline, size: 20, color: tc.tx2),
            onPressed: val > -15 ? () => onChange(val - 1) : null,
          ),
          SizedBox(
            width: 48,
            child: Text(
              '${val >= 0 ? '+' : ''}$val m',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: val == 0 ? tc.tx3 : tc.primary,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.add_circle_outline, size: 20, color: tc.primary),
            onPressed: val < 15 ? () => onChange(val + 1) : null,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CUSTOM PAINTER: KOMPAS KIBLAT RINGKAS
// ============================================================
class _QiblaCompassPainter extends CustomPainter {
  final double trueHeading;
  final double qiblaBearing;
  final bool hasCompass;
  final bool isAligned;
  final Color ringColor;
  final Color tickColor;
  final Color labelColor;
  final Color needleQiblaColor;
  final Color needleTailColor;
  final Color centerBgColor;

  const _QiblaCompassPainter({
    required this.trueHeading,
    required this.qiblaBearing,
    required this.hasCompass,
    required this.isAligned,
    required this.ringColor,
    required this.tickColor,
    required this.labelColor,
    required this.needleQiblaColor,
    required this.needleTailColor,
    required this.centerBgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 4;

    // 1. Cincin luar & dalam
    final outerRing = Paint()
      ..color = isAligned ? needleQiblaColor : ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAligned ? 2.0 : 1.4;
    canvas.drawCircle(center, radius, outerRing);

    final innerRing = Paint()
      ..color = ringColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawCircle(center, radius * 0.72, innerRing);

    // 2. Dial berputar sesuai heading utara (jika kompas aktif)
    final dialRotationRad = -(trueHeading) * (math.pi / 180.0);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(dialRotationRad);

    for (int deg = 0; deg < 360; deg += 15) {
      final rad = (deg - 90) * (math.pi / 180.0);
      final isMajor = deg % 90 == 0;
      final tickLen = isMajor ? 7.0 : 4.0;
      final p1 = Offset(
        math.cos(rad) * (radius - 2),
        math.sin(rad) * (radius - 2),
      );
      final p2 = Offset(
        math.cos(rad) * (radius - 2 - tickLen),
        math.sin(rad) * (radius - 2 - tickLen),
      );
      final tickPaint = Paint()
        ..color = isMajor ? labelColor : tickColor
        ..strokeWidth = isMajor ? 1.5 : 1.0;
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Huruf N / E / S / W
    _drawLabel(canvas, 'U', Offset(0, -(radius - 15)), labelColor, bold: true);
    _drawLabel(canvas, 'T', Offset(radius - 15, 0), labelColor);
    _drawLabel(canvas, 'S', Offset(0, radius - 15), labelColor);
    _drawLabel(canvas, 'B', Offset(-(radius - 15), 0), labelColor);
    canvas.restore();

    // 3. Jarum Kiblat (menunjuk ke azimut Ka'bah relatif terhadap layar)
    final needleAngleRad = (qiblaBearing - trueHeading) * (math.pi / 180.0);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(needleAngleRad);

    final tipLen = radius * 0.80;
    final tailLen = radius * 0.48;
    const halfWidth = 6.5;

    final frontPath = Path()
      ..moveTo(0, -tipLen)
      ..lineTo(halfWidth, 0)
      ..lineTo(-halfWidth, 0)
      ..close();
    canvas.drawPath(
      frontPath,
      Paint()..color = needleQiblaColor,
    );

    final tailPath = Path()
      ..moveTo(0, tailLen)
      ..lineTo(halfWidth * 0.8, 0)
      ..lineTo(-halfWidth * 0.8, 0)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()..color = needleTailColor,
    );
    canvas.restore();

    // 4. Titik poros tengah
    canvas.drawCircle(center, 7, Paint()..color = needleQiblaColor);
    canvas.drawCircle(center, 4, Paint()..color = centerBgColor);
    canvas.drawCircle(center, 2, Paint()..color = needleQiblaColor);
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    Color color, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: bold ? 10.5 : 9,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _QiblaCompassPainter oldDelegate) {
    return oldDelegate.trueHeading != trueHeading ||
        oldDelegate.qiblaBearing != qiblaBearing ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.hasCompass != hasCompass ||
        oldDelegate.needleQiblaColor != needleQiblaColor;
  }
}

// ============================================================
// BOTTOM SHEET PILIH LOKASI / KOTA KEMENAG / INPUT MANUAL
// ============================================================
class _LocationPickerSheet extends StatefulWidget {
  final ThemeColors tc;
  final UserLocation currentLocation;
  final VoidCallback onSelectGps;
  final void Function(KemenagCity city) onSelectCity;
  final void Function(double lat, double lng, String label) onManualCoords;

  const _LocationPickerSheet({
    required this.tc,
    required this.currentLocation,
    required this.onSelectGps,
    required this.onSelectCity,
    required this.onManualCoords,
  });

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _latCtrl = TextEditingController();
  final TextEditingController _lngCtrl = TextEditingController();
  final TextEditingController _labelCtrl = TextEditingController();

  List<KemenagCity> _cities = [];
  List<KemenagCity> _filtered = [];
  bool _loading = true;
  bool _showManualCoords = false;

  @override
  void initState() {
    super.initState();
    _latCtrl.text = widget.currentLocation.lat.toStringAsFixed(4);
    _lngCtrl.text = widget.currentLocation.lng.toStringAsFixed(4);
    _loadCities();
    _searchCtrl.addListener(_filter);
  }

  Future<void> _loadCities() async {
    final list = await KemenagPrayerService.instance.getCities();
    if (!mounted) return;
    setState(() {
      _cities = list;
      _filtered = list;
      _loading = false;
    });
  }

  void _filter() {
    final q = _searchCtrl.text.trim().toUpperCase();
    setState(() {
      _filtered = q.isEmpty
          ? _cities
          : _cities.where((c) => c.name.toUpperCase().contains(q)).toList();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tc = widget.tc;
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 12,
        ),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: tc.bd,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pilih Lokasi / Kota',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: tc.tx1,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _showManualCoords = !_showManualCoords);
                  },
                  icon: Icon(Icons.edit_location_alt_outlined,
                      size: 16, color: tc.primary),
                  label: Text(
                    _showManualCoords ? 'Daftar Kota' : 'Koordinat',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: tc.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: tc.primary,
                  side: BorderSide(color: tc.primary.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: widget.onSelectGps,
                icon: const Icon(Icons.my_location_rounded, size: 17),
                label: const Text(
                  'Deteksi Otomatis via GPS',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_showManualCoords) ...[
              TextField(
                controller: _labelCtrl,
                style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
                decoration: InputDecoration(
                  labelText: 'Nama Lokasi (opsional)',
                  filled: true,
                  fillColor: tc.bg2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _latCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          signed: true, decimal: true),
                      style: TextStyle(
                          fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
                      decoration: InputDecoration(
                        labelText: 'Latitude',
                        filled: true,
                        fillColor: tc.bg2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _lngCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          signed: true, decimal: true),
                      style: TextStyle(
                          fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
                      decoration: InputDecoration(
                        labelText: 'Longitude',
                        filled: true,
                        fillColor: tc.bg2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tc.primaryBg,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    final lat = double.tryParse(_latCtrl.text.trim());
                    final lng = double.tryParse(_lngCtrl.text.trim());
                    if (lat != null &&
                        lng != null &&
                        lat >= -90 &&
                        lat <= 90 &&
                        lng >= -180 &&
                        lng <= 180) {
                      widget.onManualCoords(lat, lng, _labelCtrl.text.trim());
                    }
                  },
                  child: const Text('Gunakan Koordinat Ini'),
                ),
              ),
            ] else ...[
              TextField(
                controller: _searchCtrl,
                style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
                decoration: InputDecoration(
                  hintText: 'Cari kota/kabupaten (mis. Bogor, Bandung)',
                  hintStyle: TextStyle(fontSize: 12.5, color: tc.tx3),
                  prefixIcon: Icon(Icons.search, size: 18, color: tc.tx3),
                  filled: true,
                  fillColor: tc.bg2,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: tc.primary))
                    : ListView.builder(
                        controller: scrollCtrl,
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final city = _filtered[i];
                          final active =
                              widget.currentLocation.kemenagCityId == city.id;
                          return ListTile(
                            dense: true,
                            title: Text(
                              city.name,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? tc.primary : tc.tx1,
                              ),
                            ),
                            trailing: active
                                ? Icon(Icons.check_circle_rounded,
                                    color: tc.primary, size: 18)
                                : null,
                            onTap: () => widget.onSelectCity(city),
                          );
                        },
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
