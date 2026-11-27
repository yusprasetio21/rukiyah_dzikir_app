// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'app_config.dart';
import 'app_theme.dart';
import 'screens/home_screen.dart';
import 'services/preferences_service.dart';
import 'services/quran_cache_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // HAPUS baris ini - tidak diperlukan
  // FlutterQuillExtensions.init();

  // Orientasi portrait saja
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load saved theme, pref, and mobile ads concurrently to boost startup speed
  final prefs = PreferencesService.instance;
  await Future.wait([
    if (AppConfig.enableAds) MobileAds.instance.initialize(),
    prefs.init(),
  ]);

  // Init cache service (load data awal di background)
  QuranCacheService.instance.initCache();

  runApp(RuqyahApp(savedTheme: prefs.theme));
}

class RuqyahApp extends StatefulWidget {
  final String savedTheme;
  const RuqyahApp({super.key, required this.savedTheme});

  @override
  State<RuqyahApp> createState() => _RuqyahAppState();

  // Akses state dari mana saja via context
  static _RuqyahAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_RuqyahAppState>()!;
}

class _RuqyahAppState extends State<RuqyahApp> {
  late String _theme;

  @override
  void initState() {
    super.initState();
    _theme = widget.savedTheme;
  }

  void setTheme(String theme) {
    setState(() => _theme = theme);
    PreferencesService.instance.saveTheme(theme);
  }

  String get theme => _theme;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Ruqyah Syar'iyyah",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
      localizationsDelegates: const [
        // Localisasi bawaan Material
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        // Localisasi untuk Quill Editor
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('id'), 
        Locale('en'), 
        Locale('ms'), 
        Locale('ar'),
      ],
      home: HomeScreen(currentTheme: _theme),
    );
  }
}