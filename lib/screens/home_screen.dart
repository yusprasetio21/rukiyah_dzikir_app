// lib/screens/home_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../data/app_data.dart';
import '../features/prayer_times/kemenag_prayer_service.dart';
import '../features/prayer_times/prayer_reminder_service.dart';
import '../features/prayer_times/prayer_settings.dart';
import '../main.dart';
import '../services/preferences_service.dart';
import '../services/quran_cache_service.dart';
import '../shared/location/location_service.dart';
import 'ayat_screen.dart';
import 'doa_screen.dart';
import 'dzikir_screen.dart';
import 'mushaf_screen.dart';
import 'notes_screen.dart';

class HomeScreen extends StatefulWidget {
  final String currentTheme;
  const HomeScreen({super.key, required this.currentTheme});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _tabCount = 5;

  int _tab = 0;
  late String _theme;
  String _fontSize = 'M';
  bool _isPreCaching = false;
  int _cacheProgress = 0;
  int _cacheTotal = 0;
  bool _isLowMemoryDevice = false;
  bool _cacheInitialized = false;

  // Lazy-initialized tab widgets: hanya Tab 0 (Ruqyah) dibuat saat startup.
  // Tab lain baru dibuat saat pertama kali dibuka agar cold start super cepat
  // dan hemat RAM pada Android/iOS lawas.
  late final List<Widget?> _screens = List<Widget?>.filled(_tabCount, null);

  @override
  void initState() {
    super.initState();
    _theme = widget.currentTheme;
    _fontSize = PreferencesService.instance.fontSize;
    _screens[0] = _buildScreenAt(0);

    // Biarkan frame pertama tampil & stabil dulu sebelum menjalankan task latar belakang
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        _initCacheAndPreload();
      });
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        _syncPrayerAlarmsOnLaunch();
      });
    });
  }

  /// Detect low-memory device (Android: <= 3GB RAM / API < 29 / Go, iOS: <= 3GB RAM / 6s-7-8-SE1-X)
  Future<void> _detectLowMemoryDevice() async {
    try {
      if (Platform.isAndroid) {
        final info = await DeviceInfoPlugin().androidInfo;
        final sdkInt = info.version.sdkInt;
        final model = info.model.toLowerCase();
        final ramMb = info.physicalRamSize;
        _isLowMemoryDevice = info.isLowRamDevice ||
            (ramMb > 0 && ramMb <= 3072) ||
            sdkInt < 29 ||
            _isAndroidLowMemoryModel(model);
      } else if (Platform.isIOS) {
        final info = await DeviceInfoPlugin().iosInfo;
        final model = info.utsname.machine.toLowerCase();
        final ramMb = info.physicalRamSize;
        _isLowMemoryDevice =
            (ramMb > 0 && ramMb <= 3072) || _isIosLowMemoryModel(model);
      }
      if (kDebugMode && _isLowMemoryDevice) {
        debugPrint('⚠️ Low-memory device detected: $_isLowMemoryDevice');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Device info error: $e');
      }
    }
  }

  bool _isAndroidLowMemoryModel(String model) {
    const lowMemKeywords = [
      'go edition',
      'android go',
      'lite',
      'mini',
      'a0',
      'a1',
      'a2',
      'a3',
      'a5',
      'a7',
      'a10',
      'a20',
      'a30',
      'redmi 7',
      'redmi 8',
      'redmi 9',
      'redmi 9a',
      'redmi 9c',
      'poco m3',
      'poco m4',
      'poco m5',
      'moto e',
      'moto g7',
      'moto g8',
      'moto g9',
      'nokia 1',
      'nokia 2',
      'nokia 3',
      'nokia 4',
      'nokia 5',
      'nokia 6',
    ];
    return lowMemKeywords.any(model.contains);
  }

  bool _isIosLowMemoryModel(String model) {
    // iPhone 6s/6s+, SE 1st gen, 7/7+, 8/8+, X, SE 2nd gen, iPad 2-3GB RAM
    const lowMemModels = [
      'iphone8,1',
      'iphone8,2',
      'iphone8,4',
      'iphone9,1',
      'iphone9,2',
      'iphone9,3',
      'iphone9,4',
      'iphone10,1',
      'iphone10,2',
      'iphone10,3',
      'iphone10,4',
      'iphone10,5',
      'iphone10,6',
      'iphone12,8',
      'ipad5,',
      'ipad6,',
      'ipad7,',
    ];
    return lowMemModels.any(model.contains);
  }

  Future<void> _syncPrayerAlarmsOnLaunch() async {
    try {
      final rules = await PrayerReminderService.instance.loadRules();
      if (!rules.any((r) => r.enabled)) return;

      final loc = await LocationService.instance.getSavedLocation();
      final settings = await PrayerSettings.load();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));

      final sToday = await KemenagPrayerService.instance.getDailySchedule(
        location: loc,
        date: today,
        settings: settings,
      );
      final sTomorrow = await KemenagPrayerService.instance.getDailySchedule(
        location: loc,
        date: tomorrow,
        settings: settings,
      );

      await PrayerReminderService.instance.syncAlarms(
        rules: rules,
        today: sToday,
        tomorrow: sTomorrow,
        nowOverride: now,
      );
    } catch (_) {}
  }

  // ============ CACHE INITIALIZATION (LAZY & MEMORY-AWARE) ============
  Future<void> _initCacheAndPreload() async {
    if (_cacheInitialized) return;
    _cacheInitialized = true;

    try {
      // Pastikan status low-memory terdeteksi SEBELUM inisialisasi cache
      await _detectLowMemoryDevice();
      if (!mounted) return;

      // 1. Init cache service (ringan: hanya setup direktori & batas LRU, tanpa
      //    membaca ribuan file JSON maupun quran_all.json saat startup)
      await QuranCacheService.instance
          .initCache(lowMemoryMode: _isLowMemoryDevice);
      if (!mounted) return;

      // 2. Pre-cache ayat ruqyah hanya pada device dengan RAM cukup
      if (!_isLowMemoryDevice) {
        await _checkAndPreCache();
      } else if (kDebugMode) {
        debugPrint('⚠️ Skipping pre-cache on low-memory device');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ Cache init error: $e');
      }
    }
  }

  Future<void> _checkAndPreCache() async {
    final edition = PreferencesService.instance.lang;

    bool allCached = true;
    for (final item in kRuqyah) {
      final surah = item['surah'] as int;
      final from = item['from'] as int;
      final to = item['to'] as int;

      final available = await QuranCacheService.instance.isAvailableOffline(
        surah,
        from,
        to,
        edition,
      );

      if (!available) {
        allCached = false;
        break;
      }
    }

    if (allCached) return;

    int total = 0;
    for (final item in kRuqyah) {
      final from = item['from'] as int;
      final to = item['to'] as int;
      total += (to - from + 1);
    }

    if (!mounted) return;
    setState(() {
      _isPreCaching = true;
      _cacheProgress = 0;
      _cacheTotal = total;
    });

    await QuranCacheService.instance.preCacheRuqyah(
      kRuqyah,
      edition,
      onProgress: (done, totalCount) {
        if (!mounted) return;
        // Throttle rebuild agar UI tetap responsif saat background download
        if (done == totalCount || done % 4 == 0) {
          setState(() {
            _cacheProgress = done;
            _cacheTotal = totalCount;
          });
        }
      },
    );

    if (mounted) {
      setState(() {
        _isPreCaching = false;
        _cacheProgress = _cacheTotal;
      });
    }
  }

  // ============ SCREENS (LAZY) ============
  Widget _buildScreenAt(int index) {
    switch (index) {
      case 0:
        return AyatScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        );
      case 1:
        return MushafScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        );
      case 2:
        return DoaScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        );
      case 3:
        return DzikirScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        );
      case 4:
      default:
        return NotesScreen(
          themeStr: _theme,
          onThemeChange: _setTheme,
        );
    }
  }

  void _setTheme(String t) {
    setState(() {
      _theme = t;
      for (int i = 0; i < _tabCount; i++) {
        if (_screens[i] != null) {
          _screens[i] = _buildScreenAt(i);
        }
      }
    });
    RuqyahApp.of(context).setTheme(t);
  }

  void _setFont(String f) {
    setState(() {
      _fontSize = f;
      for (int i = 0; i < _tabCount; i++) {
        if (_screens[i] != null) {
          _screens[i] = _buildScreenAt(i);
        }
      }
    });
    PreferencesService.instance.saveFontSize(f);
  }

  ThemeColors get tc => ThemeColors(_theme);

  // ============ BUILD ============
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Container(
        color: AppColors.g,
        child: Scaffold(
          backgroundColor: tc.bg1,
          resizeToAvoidBottomInset: true,
          body: Column(
            children: [
              if (_isPreCaching)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: tc.bg2,
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mengunduh ayat offline...',
                              style: TextStyle(fontSize: 12, color: tc.tx2),
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _cacheTotal > 0
                                    ? _cacheProgress / _cacheTotal
                                    : 0,
                                backgroundColor: tc.bg3,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(tc.primary),
                                minHeight: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${_cacheTotal > 0 ? (_cacheProgress / _cacheTotal * 100).toInt() : 0}%',
                        style: TextStyle(
                          fontSize: 12,
                          color: tc.tx2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

              // ============ MAIN CONTENT (LAZY INDEXED STACK) ============
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: List<Widget>.generate(_tabCount, (i) {
                    final screen = _screens[i];
                    if (screen == null) return const SizedBox.shrink();
                    return TickerMode(
                      enabled: i == _tab,
                      child: screen,
                    );
                  }),
                ),
              ),

              // ============ BOTTOM NAV ============
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    const tabs = [
      (
        icon: Icons.self_improvement_outlined,
        iconOn: Icons.self_improvement,
        label: 'Ruqyah',
      ),
      (
        icon: Icons.menu_book_outlined,
        iconOn: Icons.menu_book,
        label: 'Al-Quran',
      ),
      (
        icon: Icons.volunteer_activism_outlined,
        iconOn: Icons.volunteer_activism,
        label: 'Doa',
      ),
      (
        icon: Icons.wb_sunny_outlined,
        iconOn: Icons.wb_sunny,
        label: 'Dzikir',
      ),
      (
        icon: Icons.sticky_note_2_outlined,
        iconOn: Icons.sticky_note_2,
        label: 'Notes',
      ),
    ];

    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: tc.bg1,
        border: Border(top: BorderSide(color: tc.bd, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: List.generate(tabs.length, (i) {
              final on = i == _tab;
              return Expanded(
                child: InkWell(
                  onTap: () {
                    if (i == _tab) return;
                    HapticFeedback.selectionClick();
                    setState(() {
                      _tab = i;
                      _screens[i] ??= _buildScreenAt(i);
                    });
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: on ? tc.primary : Colors.transparent,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Icon(
                        on ? tabs[i].iconOn : tabs[i].icon,
                        color: on ? tc.primary : tc.tx3,
                        size: 24,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tabs[i].label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: on ? FontWeight.w600 : FontWeight.normal,
                          color: on ? tc.primary : tc.tx3,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: bottomInset),
        ],
      ),
    );
  }
}
