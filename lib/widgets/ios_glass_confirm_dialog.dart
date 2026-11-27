// lib/widgets/ios_glass_confirm_dialog.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';

/// Menampilkan pop-up modal konfirmasi transparan ala iOS 27 (Liquid Glass)
/// sebelum menyimpan penanda "Terakhir Dibaca" ke database.
/// Mengembalikan `true` hanya jika user menekan tombol `OK`.
Future<bool> showIosGlassMarkReadConfirmDialog({
  required BuildContext context,
  required String themeStr,
  required String scopeLabel, // 'Surah', 'Pages', atau 'Juz'
  required String targetLabel,
  String? previousLabel,
}) async {
  HapticFeedback.lightImpact();

  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup konfirmasi',
    barrierColor: Colors.black.withValues(alpha: 0.34),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogCtx, anim1, anim2) {
      return _IosGlassMarkReadModal(
        themeStr: themeStr,
        scopeLabel: scopeLabel,
        targetLabel: targetLabel,
        previousLabel: previousLabel,
      );
    },
    transitionBuilder: (ctx, anim, secondaryAnim, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );

  return result == true;
}

class _IosGlassMarkReadModal extends StatelessWidget {
  final String themeStr;
  final String scopeLabel;
  final String targetLabel;
  final String? previousLabel;

  const _IosGlassMarkReadModal({
    required this.themeStr,
    required this.scopeLabel,
    required this.targetLabel,
    this.previousLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors(themeStr);
    final isDark = themeStr == 'dark';
    final isSepia = themeStr == 'sepia';

    // Palet kaca transparan ala iOS 27 Liquid Glass
    final List<Color> glassGradient = isDark
        ? [
            const Color(0xFF1E2836).withValues(alpha: 0.66),
            const Color(0xFF121822).withValues(alpha: 0.54),
          ]
        : isSepia
            ? [
                const Color(0xFFFAF3E8).withValues(alpha: 0.72),
                const Color(0xFFF2E6D6).withValues(alpha: 0.56),
              ]
            : [
                Colors.white.withValues(alpha: 0.72),
                const Color(0xFFF4F8F6).withValues(alpha: 0.54),
              ];

    final Color rimColor = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.85);

    final Color titleColor = isDark
        ? Colors.white
        : isSepia
            ? const Color(0xFF2C1E0F)
            : const Color(0xFF111827);

    final Color bodyColor = isDark
        ? Colors.white.withValues(alpha: 0.80)
        : isSepia
            ? const Color(0xFF5C4A32)
            : const Color(0xFF374151);

    final Color warnColor = isDark
        ? const Color(0xFFFFB74D)
        : const Color(0xFFD97706);

    final Color okAccent = isDark ? const Color(0xFF4ADE80) : tc.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: glassGradient,
                    ),
                    border: Border.all(color: rimColor, width: 1.25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
                        blurRadius: 34,
                        spreadRadius: -4,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Badge ikon warning transparan
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              warnColor.withValues(alpha: 0.28),
                              warnColor.withValues(alpha: 0.10),
                            ],
                          ),
                          border: Border.all(
                            color: warnColor.withValues(alpha: 0.48),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: warnColor,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Konfirmasi Tandai Baca',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                          letterSpacing: -0.25,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Pill target yang akan ditandai
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: (isDark ? Colors.white : tc.primary)
                              .withValues(alpha: isDark ? 0.08 : 0.09),
                          border: Border.all(
                            color: (isDark ? Colors.white : tc.primary)
                                .withValues(alpha: isDark ? 0.16 : 0.20),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'BAGIAN ${scopeLabel.toUpperCase()}',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: okAccent,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              targetLabel,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: titleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        previousLabel != null
                            ? 'Penanda terakhir dibaca pada bagian $scopeLabel akan diperbarui dan menggantikan tanda sebelumnya ($previousLabel). Simpan sekarang?'
                            : 'Apakah Anda setuju untuk menyimpan ayat ini sebagai penanda terakhir dibaca di bagian $scopeLabel?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.2,
                          height: 1.5,
                          color: bodyColor,
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Baris tombol Batal & OK bergaya pill iOS 27
                      Row(
                        children: [
                          Expanded(
                            child: _GlassActionButton(
                              label: 'Batal',
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.of(context).pop(false);
                              },
                              backgroundColor: isDark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : Colors.black.withValues(alpha: 0.06),
                              borderColor: isDark
                                  ? Colors.white.withValues(alpha: 0.18)
                                  : Colors.black.withValues(alpha: 0.10),
                              textColor: titleColor,
                              isPrimary: false,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GlassActionButton(
                              label: 'OK',
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                Navigator.of(context).pop(true);
                              },
                              backgroundColor: tc.primaryBg.withValues(
                                alpha: isDark ? 0.85 : 0.88,
                              ),
                              borderColor: Colors.white.withValues(
                                alpha: isDark ? 0.30 : 0.45,
                              ),
                              textColor: Colors.white,
                              isPrimary: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final bool isPrimary;

  const _GlassActionButton({
    required this.label,
    required this.onTap,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: backgroundColor,
            border: Border.all(color: borderColor, width: 1.1),
            boxShadow: isPrimary
                ? [
                    BoxShadow(
                      color: backgroundColor.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13.5,
                fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
