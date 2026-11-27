import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppColors {
  // Green primary
  static const g = Color(0xFF1A4A3A);
  static const gDark = Color(0xFF4CC88E);
  static const gDarkSolid = Color(0xFF1F7A54);
  static const gLight = Color(0xFFE8F5EE);
  static const gMint = Color(0xFF7ECBA8);

  // Light theme
  static const bg1Light = Color(0xFFFFFFFF);
  static const bg2Light = Color(0xFFF8F9FA);
  static const bg3Light = Color(0xFFF0F4F0);
  static const tx1Light = Color(0xFF1A1A2E);
  static const tx2Light = Color(0xFF4A4A5A);
  static const tx3Light = Color(0xFF888899);
  static const bdLight = Color(0xFFE8ECEF);

  // Dark theme - FIXED for better contrast
  static const bg1Dark = Color(0xFF0D1117);
  static const bg2Dark = Color(0xFF161B22);
  static const bg3Dark = Color(0xFF1C2333);
  static const tx1Dark = Color(0xFFF0F6FC);
  static const tx2Dark = Color(0xFFC9D1D9);
  static const tx3Dark = Color(0xFF8B949E);
  static const bdDark = Color(0xFF30363D);
  static const glDark = Color(0xFF1A3A2A);

  // Sepia theme
  static const bg1Sepia = Color(0xFFF5EFE6);
  static const bg2Sepia = Color(0xFFEDE4D6);
  static const bg3Sepia = Color(0xFFE8DECE);
  static const tx1Sepia = Color(0xFF2C1E0F);
  static const tx2Sepia = Color(0xFF5C4A32);
  static const tx3Sepia = Color(0xFF9A8570);
  static const bdSepia = Color(0xFFD4C5B0);
  static const gSepia = Color(0xFF7A4F2E);
  static const glSepia = Color(0xFFF0E6D4);
  static const gmSepia = Color(0xFFC4956A);

  // Arabic dark mint
  static const arabicDark = Color(0xFFA8D8C0);
}

class AppTheme {
  static ThemeData light() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: 'Poppins',
        primaryColor: AppColors.g,
        scaffoldBackgroundColor: AppColors.bg1Light,
        colorScheme: ColorScheme.light(
          primary: AppColors.g,
          secondary: AppColors.gMint,
          surface: AppColors.bg1Light,
          background: AppColors.bg3Light,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.g,
          foregroundColor: Colors.white,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: AppColors.g,
            statusBarIconBrightness: Brightness.light,
          ),
        ),
        dividerColor: AppColors.bdLight,
        cardColor: AppColors.bg1Light,
        // Hapus CardTheme karena parameter tidak kompatibel
        listTileTheme: ListTileThemeData(
          tileColor: AppColors.bg1Light,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Poppins',
        primaryColor: AppColors.gDark,
        scaffoldBackgroundColor: AppColors.bg1Dark,
        colorScheme: ColorScheme.dark(
          primary: AppColors.gDark,
          secondary: AppColors.gMint,
          surface: AppColors.bg2Dark,
          background: AppColors.bg3Dark,
          onSurface: AppColors.tx1Dark,
          onBackground: AppColors.tx1Dark,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.g,
          foregroundColor: Colors.white,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: AppColors.g,
            statusBarIconBrightness: Brightness.light,
          ),
        ),
        dividerColor: AppColors.bdDark,
        cardColor: AppColors.bg2Dark,
        // Hapus CardTheme karena parameter tidak kompatibel
        listTileTheme: ListTileThemeData(
          tileColor: AppColors.bg2Dark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: AppColors.tx1Dark),
          bodyMedium: TextStyle(color: AppColors.tx2Dark),
          titleLarge: TextStyle(color: AppColors.tx1Dark),
          titleMedium: TextStyle(color: AppColors.tx1Dark),
          labelLarge: TextStyle(color: AppColors.tx1Dark),
        ),
      );
}

// Helper extension untuk warna sepia / themed
class ThemeColors {
  final String theme;
  ThemeColors(this.theme);

  bool get isDark => theme == 'dark';
  bool get isSepia => theme == 'sepia';

  Color get bg1 => isDark ? AppColors.bg1Dark : isSepia ? AppColors.bg1Sepia : AppColors.bg1Light;
  Color get bg2 => isDark ? AppColors.bg2Dark : isSepia ? AppColors.bg2Sepia : AppColors.bg2Light;
  Color get bg3 => isDark ? AppColors.bg3Dark : isSepia ? AppColors.bg3Sepia : AppColors.bg3Light;
  Color get tx1 => isDark ? AppColors.tx1Dark : isSepia ? AppColors.tx1Sepia : AppColors.tx1Light;
  Color get tx2 => isDark ? AppColors.tx2Dark : isSepia ? AppColors.tx2Sepia : AppColors.tx2Light;
  Color get tx3 => isDark ? AppColors.tx3Dark : isSepia ? AppColors.tx3Sepia : AppColors.tx3Light;
  Color get bd => isDark ? AppColors.bdDark : isSepia ? AppColors.bdSepia : AppColors.bdLight;
  Color get gl => isDark ? AppColors.glDark : isSepia ? AppColors.glSepia : AppColors.gLight;
  Color get primary => isDark ? AppColors.gDark : isSepia ? AppColors.gSepia : AppColors.g;
  Color get primaryBg => isDark ? AppColors.gDarkSolid : isSepia ? AppColors.gSepia : AppColors.g;
  Color get mint => isSepia ? AppColors.gmSepia : AppColors.gMint;
  Color get arabicColor => isDark ? AppColors.arabicDark : primary;
}