// lib/widgets/common_topbar.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';

class CommonTopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;
  final Widget? extra;
  final bool isTransparent;

  const CommonTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
    this.extra,
    this.isTransparent = false,
  });

  ThemeColors get tc => ThemeColors(themeStr);

  @override
  Widget build(BuildContext context) {
    // Set status bar style - SELALU terang karena background hijau
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));

    final mq = MediaQuery.of(context);
    final scale = (mq.size.width / 360).clamp(0.85, 1.3);
    final topInset = mq.viewPadding.top;
    final fsReduce = topInset == 0 ? 0.85 : 1.0;
    
    // SELALU menggunakan warna hijau (AppColors.g) - KONSISTEN dengan AyatScreen
    Color bgColor;
    if (isTransparent) {
      bgColor = Colors.transparent;
    } else {
      bgColor = AppColors.g; // SELALU HIJAU
    }

    return Container(
      color: bgColor,
      child: Padding(
        padding: EdgeInsets.only(
          top: topInset + 12,
          bottom: 12,
          left: 18 * scale,
          right: 18 * scale,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: ((20 * scale).clamp(16, 24)) * fsReduce,
                      fontWeight: FontWeight.w700,
                      color: Colors.white, // SELALU PUTIH
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: ((12 * scale).clamp(10, 14)) * fsReduce,
                      color: Colors.white.withOpacity(0.8), // SELALU PUTIH
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (extra != null) ...[
                  extra!,
                  const SizedBox(width: 6),
                ],
                _buildFontSizeButton(context, scale),
                const SizedBox(width: 2),
                _buildThemeButton(context, scale),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFontSizeButton(BuildContext context, double scale) {
    final mq = MediaQuery.of(context);
    final topInset = mq.viewPadding.top;
    final fsReduce = topInset == 0 ? 0.85 : 1.0;
    return PopupMenuButton<String>(
      initialValue: fontSize,
      onSelected: onFontChange,
        icon: Icon(
        Icons.format_size,
        color: Colors.white.withOpacity(0.9), // SELALU PUTIH
        size: ((22 * scale).clamp(18, 26)) * fsReduce,
      ),
      offset: const Offset(0, 44),
      color: tc.bg2,
      elevation: 8,
      shadowColor: Colors.black.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: tc.bd.withOpacity(0.2), width: 0.5),
      ),
      itemBuilder: (context) =>
          ['S', 'M', 'L', 'XL', 'XXL', 'XXXL'].map((size) {
        final active = size == fontSize;
        return PopupMenuItem<String>(
          value: size,
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                size,
                style: TextStyle(
                  color: active ? tc.primary : tc.tx1,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              if (active)
                Icon(
                  Icons.check_circle_rounded,
                  color: tc.primary,
                  size: 18,
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildThemeButton(BuildContext context, double scale) {
    final mq = MediaQuery.of(context);
    final topInset = mq.viewPadding.top;
    final fsReduce = topInset == 0 ? 0.85 : 1.0;
    final themes = [
      {
        'key': 'light',
        'name': 'Light',
        'color1': const Color(0xFFF5F7FA),
        'color2': const Color(0xFFE8EDF2),
      },
      {
        'key': 'dark',
        'name': 'Dark',
        'color1': const Color(0xFF1A1A2E),
        'color2': const Color(0xFF16213E),
      },
      {
        'key': 'sepia',
        'name': 'Sepia',
        'color1': const Color(0xFFF5EFE6),
        'color2': const Color(0xFFE8DECE),
      },
    ];

    return PopupMenuButton<String>(
      initialValue: themeStr,
      onSelected: onThemeChange,
        icon: Icon(
        Icons.palette_outlined,
        color: Colors.white.withOpacity(0.9), // SELALU PUTIH
        size: ((22 * scale).clamp(18, 26)) * fsReduce,
      ),
      offset: const Offset(0, 44),
      color: tc.bg2,
      elevation: 8,
      shadowColor: Colors.black.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: tc.bd.withOpacity(0.2), width: 0.5),
      ),
      itemBuilder: (context) => themes.map((t) {
        final active = t['key'] == themeStr;
        return PopupMenuItem<String>(
          value: t['key'] as String,
          height: 40,
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: active ? tc.primary : tc.bd,
                    width: active ? 2 : 1,
                  ),
                  gradient: LinearGradient(
                    colors: [t['color1'] as Color, t['color2'] as Color],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  t['name'] as String,
                  style: TextStyle(
                    color: active ? tc.primary : tc.tx1,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
              if (active)
                Icon(
                  Icons.check_circle_rounded,
                  color: tc.primary,
                  size: 18,
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
}