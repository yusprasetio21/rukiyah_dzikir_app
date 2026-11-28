// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../app_config.dart';
import '../app_theme.dart';
import '../main.dart';
import '../data/app_data.dart';
import '../services/preferences_service.dart';
import '../services/quran_cache_service.dart';
import '../features/prayer_times/kemenag_prayer_service.dart';
import '../features/prayer_times/prayer_reminder_service.dart';
import '../features/prayer_times/prayer_settings.dart';
import '../shared/location/location_service.dart';
import 'ayat_screen.dart';
import 'mushaf_screen.dart';
import 'doa_screen.dart';
import 'dzikir_screen.dart';
import 'notes_screen.dart';

class HomeScreen extends StatefulWidget {
  final String currentTheme;
  const HomeScreen({super.key, required this.currentTheme});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _tab = 0;
  late String _theme;
  String _fontSize = 'M';
  // network status not stored locally here
  bool _isPreCaching = false;
  int _cacheProgress = 0;
  int _cacheTotal = 0;

  BannerAd? _banner;
  bool _bannerLoaded = false;

  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _theme = widget.currentTheme;
    _fontSize = PreferencesService.instance.fontSize;
    _checkOnline();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (AppConfig.enableAds) {
        _initBanner();
      }
      _initCacheAndPreload(); // Panggil di sini
      _syncPrayerAlarmsOnLaunch();
    });

    _screens = _buildScreens();
  }

  @override
  void dispose() {
    _banner?.dispose();
    super.dispose();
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

  // ============ CACHE INITIALIZATION ============
  Future<void> _initCacheAndPreload() async {
    try {
      // 1. Init cache service (load existing cache ke memory)
      await QuranCacheService.instance.initCache();
      
      // 2. Cek apakah perlu pre-cache
      await _checkAndPreCache();
    } catch (e) {
      print('⚠️ Cache init error: $e');
    }
  }

  Future<void> _checkAndPreCache() async {
    final edition = PreferencesService.instance.lang;
    
    // Cek apakah semua ayat sudah di-cache
    bool allCached = true;
    for (final item in kRuqyah) {
      final surah = item['surah'] as int;
      final from = item['from'] as int;
      final to = item['to'] as int;
      
      final available = await QuranCacheService.instance.isAvailableOffline(
        surah, 
        from, 
        to, 
        edition
      );
      
      if (!available) {
        allCached = false;
        break;
      }
    }
    
    // Kalau sudah semua di-cache, tidak perlu pre-cache lagi
    if (allCached) {
      print('✅ All ayat already cached!');
      return;
    }
    
    // Kalau belum, mulai pre-cache di background
    print('🔄 Starting pre-cache...');
    setState(() {
      _isPreCaching = true;
      _cacheProgress = 0;
    });
    
    // Hitung total untuk progress
    int total = 0;
    for (final item in kRuqyah) {
      final from = item['from'] as int;
      final to = item['to'] as int;
      total += (to - from + 1);
    }
    _cacheTotal = total;
    
    // Jalankan pre-cache dengan progress
    await QuranCacheService.instance.preCacheRuqyah(
      kRuqyah, 
      edition,
      onProgress: (done, total) {
        if (mounted) {
          setState(() {
            _cacheProgress = done;
            _cacheTotal = total;
          });
        }
      },
    );
    
    if (mounted) {
      setState(() {
        _isPreCaching = false;
        _cacheProgress = _cacheTotal;
      });
      print('✅ Pre-cache complete!');
    }
  }

  // ============ NETWORK CHECK ============
  Future<void> _checkOnline() async {
    try {
      final r = await InternetAddress.lookup('api.alquran.cloud')
          .timeout(const Duration(seconds: 5));
      print('Network check: ${r.isNotEmpty}');
    } catch (_) {
      print('Network check failed');
    }
  }

  // ============ AD BANNER ============
  Future<void> _initBanner() async {
    if (!AppConfig.enableAds || !mounted) return;

    final id = Platform.isAndroid
        ? 'ca-app-pub-3940256099942544/6300978111' // test ID
        : 'ca-app-pub-3940256099942544/2934735716';

    final width = MediaQuery.of(context).size.width.truncate();
    final adSize =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);

    if (adSize == null || !mounted) return;

    _banner = BannerAd(
      adUnitId: id,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _bannerLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) setState(() => _banner = null);
        },
      ),
    )..load();
  }

  // ============ SCREENS ============
  List<Widget> _buildScreens() => [
        AyatScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        ),
        MushafScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        ),
        DoaScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        ),
        DzikirScreen(
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: _setTheme,
          onFontChange: _setFont,
        ),
        NotesScreen(
          themeStr: _theme,
          onThemeChange: _setTheme,
        ),
      ];

  void _setTheme(String t) {
    setState(() => _theme = t);
    RuqyahApp.of(context).setTheme(t);
    _rebuildScreens();
  }

  void _setFont(String f) {
    setState(() => _fontSize = f);
    PreferencesService.instance.saveFontSize(f);
    _rebuildScreens();
  }

  void _rebuildScreens() {
    setState(() => _screens = _buildScreens());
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
              // ============ PROGRESS INDICATOR (opsional) ============
              if (_isPreCaching)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: tc.bg2,
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mengunduh ayat offline...',
                              style: TextStyle(
                                fontSize: 12,
                                color: tc.tx2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _cacheTotal > 0 
                                    ? _cacheProgress / _cacheTotal 
                                    : 0,
                                backgroundColor: tc.bg3,
                                valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
                                minHeight: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${(_cacheProgress / _cacheTotal * 100).toInt()}%',
                        style: TextStyle(
                          fontSize: 12,
                          color: tc.tx2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              
              // ============ MAIN CONTENT ============
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: _screens,
                ),
              ),

              // ============ BOTTOM NAV ============
              _buildBottomNav(),

              // ============ AD BANNER ============
              _buildAdBanner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final tabs = [
      {
        'icon': Icons.self_improvement_outlined,
        'iconOn': Icons.self_improvement,
        'label': 'Ruqyah',
      },
      {
        'icon': Icons.menu_book_outlined,
        'iconOn': Icons.menu_book,
        'label': 'Al-Quran',
      },
      {
        'icon': Icons.volunteer_activism_outlined,
        'iconOn': Icons.volunteer_activism,
        'label': 'Doa',
      },
      {
        'icon': Icons.wb_sunny_outlined,
        'iconOn': Icons.wb_sunny,
        'label': 'Dzikir',
      },
      {
        'icon': Icons.sticky_note_2_outlined,
        'iconOn': Icons.sticky_note_2,
        'label': 'Notes',
      },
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
                    HapticFeedback.selectionClick();
                            setState(() => _tab = i);
                            // Rebuild screens to reset any embedded reader state
                            _rebuildScreens();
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
                        on
                            ? tabs[i]['iconOn'] as IconData
                            : tabs[i]['icon'] as IconData,
                        color: on ? tc.primary : tc.tx3,
                        size: 24,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tabs[i]['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              on ? FontWeight.w600 : FontWeight.normal,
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

  Widget _buildAdBanner() {
    if (!AppConfig.enableAds) return const SizedBox.shrink();
    if (_bannerLoaded && _banner != null) {
      return Center(
        child: SizedBox(
          width: _banner!.size.width.toDouble(),
          height: _banner!.size.height.toDouble(),
          child: AdWidget(ad: _banner!),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}