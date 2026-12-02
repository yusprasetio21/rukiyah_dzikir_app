// lib/main.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'app_theme.dart';
import 'screens/home_screen.dart';
import 'services/preferences_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Orientasi portrait saja (jangan block startup jika platform call lambat)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load saved theme & prefs ONLY (ringan & wajib)
  // Cache Al-Quran & jadwal salat di-lazy-load setelah frame pertama tampil
  final prefs = PreferencesService.instance;
  try {
    await prefs.init();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('⚠️ Preferences init warning: $e');
    }
  }

  runApp(RuqyahApp(savedTheme: prefs.theme));
}

class RuqyahApp extends StatefulWidget {
  final String savedTheme;
  const RuqyahApp({super.key, required this.savedTheme});

  @override
  State<RuqyahApp> createState() => RuqyahAppState();

  // Akses state dari mana saja via context
  static RuqyahAppState of(BuildContext context) =>
      context.findAncestorStateOfType<RuqyahAppState>()!;
}

class RuqyahAppState extends State<RuqyahApp> {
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
