// lib/screens/mushaf_book_screen.dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../services/preferences_service.dart';
import '../services/quran_cache_service.dart';
import '../widgets/ios_glass_confirm_dialog.dart';

/// Helper pembagi angka Arab-Indic
String _arabicIndic(int n) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) {
    final d = int.tryParse(c);
    return d == null ? c : digits[d];
  }).join();
}

String _cleanText(String text) {
  return text
      .replaceAll('\n', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const List<String> _bismillahVariants = [
  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
  'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
  'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
];

String _stripDiacritics(String s) =>
    s.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED\u0670]'), '');

Map<String, String?> _splitBismillah(String text, int surah, int ayahNumber) {
  if (surah == 1 || surah == 9 || ayahNumber != 1) {
    return {'bismillah': null, 'rest': text};
  }

  final trimmed = text.trim();

  for (final b in _bismillahVariants) {
    if (trimmed.startsWith(b)) {
      final rest = trimmed.substring(b.length).trim();
      return {'bismillah': b, 'rest': rest};
    }
  }

  final strippedText = _stripDiacritics(trimmed);
  for (final b in _bismillahVariants) {
    final strippedB = _stripDiacritics(b);
    if (strippedText.startsWith(strippedB)) {
      final words = trimmed.split(' ');
      if (words.length >= 4) {
        final possibleBismillah = words.sublist(0, 4).join(' ');
        final strippedPossible = _stripDiacritics(possibleBismillah);
        if (strippedPossible == strippedB) {
          return {
            'bismillah': possibleBismillah,
            'rest': words.sublist(4).join(' '),
          };
        }
      }
    }
  }

  final words = trimmed.split(' ');
  if (words.length >= 4) {
    final firstWord = words[0];
    if (firstWord.contains('بسم') ||
        firstWord.contains('بِسْم') ||
        firstWord.contains('بِسۡم')) {
      return {
        'bismillah': words.sublist(0, 4).join(' '),
        'rest': words.sublist(4).join(' '),
      };
    }
  }

  return {'bismillah': null, 'rest': text};
}

/// Skema warna tajwid
const Map<String, Color> _tajweedColors = {
  'ham_wasl': Color(0xFFAAAAAA),
  'silent': Color(0xFFAAAAAA),
  'laam_shamsiyah': Color(0xFFAAAAAA),
  'madda_normal': Color(0xFF26BFFD),
  'madda_permissible': Color(0xFF1974D2),
  'madda_necessary': Color(0xFFAA0000),
  'madda_obligatory': Color(0xFF2144C1),
  'qalaqah': Color(0xFFDD6B20),
  'ikhafa': Color(0xFFFF7E1E),
  'ikhafa_shafawi': Color(0xFFD500B7),
  'iqlab': Color(0xFF26BFFD),
  'idgham_ghunnah': Color(0xFF169777),
  'idgham_wo_ghunnah': Color(0xFF169200),
  'idgham_shafawi': Color(0xFF58B800),
  'idgham_mutajanisayn': Color(0xFFA1A1A1),
  'idgham_mutaqaribayn': Color(0xFFA1A1A1),
  'ghunnah': Color(0xFFFF7E1E),
};

const Map<String, String> _tajweedCodeToClass = {
  'h': 'ham_wasl',
  's': 'silent',
  'l': 'laam_shamsiyah',
  'n': 'madda_normal',
  'p': 'madda_permissible',
  'm': 'madda_necessary',
  'q': 'qalaqah',
  'o': 'madda_obligatory',
  'c': 'ikhafa_shafawi',
  'f': 'ikhafa',
  'w': 'idgham_shafawi',
  'i': 'iqlab',
  'a': 'idgham_ghunnah',
  'u': 'idgham_wo_ghunnah',
  'd': 'idgham_mutajanisayn',
  'b': 'idgham_mutaqaribayn',
  'g': 'ghunnah',
};

final RegExp _tajweedRawRegex =
    RegExp(r'\[([a-z])(?::[^\[\]]*)?\[([^\[\]]*)\]');

List<InlineSpan> _tajweedSpans(
  String raw,
  TextStyle baseStyle,
  TapGestureRecognizer recognizer,
) {
  final spans = <InlineSpan>[];
  int last = 0;

  for (final m in _tajweedRawRegex.allMatches(raw)) {
    if (m.start > last) {
      final plain = raw
          .substring(last, m.start)
          .replaceAll('\n', ' ')
          .replaceAll(RegExp(r'\s+'), ' ');
      if (plain.isNotEmpty) {
        spans.add(TextSpan(text: plain, style: baseStyle, recognizer: recognizer));
      }
    }

    final code = m.group(1)!;
    final txt = (m.group(2) ?? '')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final cls = _tajweedCodeToClass[code];
    final color = cls != null ? _tajweedColors[cls] : null;

    if (txt.isNotEmpty) {
      spans.add(TextSpan(
        text: txt,
        style: baseStyle.copyWith(color: color ?? baseStyle.color),
        recognizer: recognizer,
      ));
    }
    last = m.end;
  }

  if (last < raw.length) {
    final plain = raw
        .substring(last)
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (plain.isNotEmpty) {
      spans.add(TextSpan(text: plain, style: baseStyle, recognizer: recognizer));
    }
  }

  if (spans.isEmpty) {
    spans.add(TextSpan(text: _cleanText(raw), style: baseStyle, recognizer: recognizer));
  }
  return spans;
}

// ============================================================
// WIDGET: MEDALI TANDA AKHIR AYAT OTENTIK ALA MUSHAF MADINAH
// ============================================================
class AyahMedallionWidget extends StatelessWidget {
  final int ayahNumber;
  final double fontSize;
  final Color medallionColor;
  final Color? highlightColor;
  final String themeStr;
  final EdgeInsetsGeometry? margin;

  const AyahMedallionWidget({
    super.key,
    required this.ayahNumber,
    required this.fontSize,
    required this.medallionColor,
    this.highlightColor,
    required this.themeStr,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    // Ukuran proporsional dengan font ayat
    final double size = (fontSize * 0.98).clamp(26.0, 36.0);
    final double numFontSize = (size * 0.40).clamp(10.0, 15.0);

    return Container(
      width: size,
      height: size,
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: CustomPaint(
        painter: _MadinahAyahMedallionPainter(
          medallionColor: medallionColor,
          highlightColor: highlightColor,
          themeStr: themeStr,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              _arabicIndic(ayahNumber),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: numFontSize,
                fontWeight: FontWeight.bold,
                color: medallionColor,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MadinahAyahMedallionPainter extends CustomPainter {
  final Color medallionColor;
  final Color? highlightColor;
  final String themeStr;

  _MadinahAyahMedallionPainter({
    required this.medallionColor,
    this.highlightColor,
    required this.themeStr,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1.5;

    // Background highlight jika ayat ditandai
    if (highlightColor != null) {
      final bgPaint = Paint()
        ..color = highlightColor!
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius + 1.2, bgPaint);
    }

    final strokePaint = Paint()
      ..color = medallionColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // 1. Roset 8 Kelopak Geometris Madinah (Octagonal Star Flower)
    final path = Path();
    const int numPoints = 8;
    for (int i = 0; i < numPoints; i++) {
      final double angle = i * (math.pi / 4);
      final double rOuter = radius;
      final double rInner = radius * 0.82;

      final double pX = center.dx + rOuter * math.cos(angle);
      final double pY = center.dy + rOuter * math.sin(angle);

      final double nextA = angle + (math.pi / 8);
      final double inX = center.dx + rInner * math.cos(nextA);
      final double inY = center.dy + rInner * math.sin(nextA);

      if (i == 0) {
        path.moveTo(pX, pY);
      } else {
        path.lineTo(pX, pY);
      }
      path.lineTo(inX, inY);
    }
    path.close();

    final fillPaint = Paint()
      ..color = medallionColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    // 2. Lingkaran Konsentris Dalam (Bingkai Angka)
    final innerCirclePaint = Paint()
      ..color = medallionColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(center, radius * 0.68, innerCirclePaint);

    // 3. Titik-titik Emas Ornamen Khas Madinah di Tiap Penjuru
    final dotPaint = Paint()
      ..color = medallionColor
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 8; i++) {
      final double angle = i * (math.pi / 4);
      final double dX = center.dx + (radius * 0.98) * math.cos(angle);
      final double dY = center.dy + (radius * 0.98) * math.sin(angle);
      canvas.drawCircle(Offset(dX, dY), 0.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MadinahAyahMedallionPainter oldDelegate) {
    return oldDelegate.medallionColor != medallionColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.themeStr != themeStr;
  }
}

// ============================================================
// PAINTER: BINGKAI BATIK ILUMINASI KHAS MUSHAF MADINAH / MAKKAH
// ============================================================
class MushafIslamicBorderPainter extends CustomPainter {
  final String themeStr;
  final bool isSpecialFirstPages; // Halaman 1 & 2 (Grand Illumination)
  final bool isRightPage;

  const MushafIslamicBorderPainter({
    required this.themeStr,
    this.isSpecialFirstPages = false,
    this.isRightPage = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final Color goldPrimary;
    final Color goldSecondary;
    final Color emeraldAccent;

    if (themeStr == 'dark') {
      goldPrimary = const Color(0xFFE2BF65);
      goldSecondary = const Color(0xFFAA8634);
      emeraldAccent = const Color(0xFF2E7259);
    } else if (themeStr == 'sepia') {
      goldPrimary = const Color(0xFFB88938);
      goldSecondary = const Color(0xFF865D20);
      emeraldAccent = const Color(0xFF2F5943);
    } else {
      // Light: Emas tembaga berpadu hijau zamrud otentik Madinah di atas putih bersih
      goldPrimary = const Color(0xFFBFA054);
      goldSecondary = const Color(0xFF8C7030);
      emeraldAccent = const Color(0xFF1E5E44);
    }

    const double margin = 8.0;
    final double bandWidth = isSpecialFirstPages ? 16.0 : 12.0;

    final outerRect = Rect.fromLTWH(margin, margin, size.width - margin * 2, size.height - margin * 2);
    final innerRect = Rect.fromLTWH(
      outerRect.left + bandWidth,
      outerRect.top + bandWidth,
      outerRect.width - bandWidth * 2,
      outerRect.height - bandWidth * 2,
    );

    // 1. Tashrifat Emas (Mahkota Gerigi Halus Khas Mushaf Madinah di Tepian Luar)
    _drawMadinahTashrifat(canvas, outerRect, goldPrimary);

    // 2. Garis Luar Ganda Berhias (Outer Double Fillets)
    final outerStroke = Paint()
      ..color = goldPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRRect(RRect.fromRectAndRadius(outerRect, const Radius.circular(3)), outerStroke);

    // 3. Garis Dalam Ganda (Inner Stepped Fillets)
    final innerStroke = Paint()
      ..color = goldPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawRRect(RRect.fromRectAndRadius(innerRect, const Radius.circular(2)), innerStroke);

    final innerFineStroke = Paint()
      ..color = emeraldAccent.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawRRect(RRect.fromRectAndRadius(innerRect.inflate(1.8), const Radius.circular(2)), innerFineStroke);

    // 4. Pita Sulur Anyaman Guilloche Emas & Zamrud Madinah
    _drawMadinahGuillocheBand(canvas, outerRect, innerRect, goldSecondary, emeraldAccent);

    // 5. Ornamen 4 Sudut Kubah Palmette Mekar (Shamsah Sudut Madinah)
    _drawMadinahCornerPalmette(canvas, outerRect.topLeft, innerRect.topLeft, 0, goldPrimary, emeraldAccent);
    _drawMadinahCornerPalmette(canvas, outerRect.topRight, innerRect.topRight, 1, goldPrimary, emeraldAccent);
    _drawMadinahCornerPalmette(canvas, outerRect.bottomRight, innerRect.bottomRight, 2, goldPrimary, emeraldAccent);
    _drawMadinahCornerPalmette(canvas, outerRect.bottomLeft, innerRect.bottomLeft, 3, goldPrimary, emeraldAccent);

    // 6. Mahkota Iluminasi Penuh Khusus Halaman 1 & 2 (Grand Mihrab Arch)
    if (isSpecialFirstPages) {
      _drawGrandMihrabArch(canvas, outerRect, innerRect, goldPrimary, emeraldAccent);
    }
  }

  void _drawMadinahTashrifat(Canvas canvas, Rect r, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.80)
      ..style = PaintingStyle.fill;

    const double step = 9.0;
    const double size = 2.0;

    // Atas & Bawah
    for (double x = r.left + 16; x < r.right - 16; x += step) {
      final pTop = Path()
        ..moveTo(x, r.top)
        ..lineTo(x - size * 0.8, r.top - size * 1.2)
        ..lineTo(x, r.top - size * 2.4)
        ..lineTo(x + size * 0.8, r.top - size * 1.2)
        ..close();
      canvas.drawPath(pTop, paint);

      final pBot = Path()
        ..moveTo(x, r.bottom)
        ..lineTo(x - size * 0.8, r.bottom + size * 1.2)
        ..lineTo(x, r.bottom + size * 2.4)
        ..lineTo(x + size * 0.8, r.bottom + size * 1.2)
        ..close();
      canvas.drawPath(pBot, paint);
    }

    // Kiri & Kanan
    for (double y = r.top + 16; y < r.bottom - 16; y += step) {
      final pLeft = Path()
        ..moveTo(r.left, y)
        ..lineTo(r.left - size * 1.2, y - size * 0.8)
        ..lineTo(r.left - size * 2.4, y)
        ..lineTo(r.left - size * 1.2, y + size * 0.8)
        ..close();
      canvas.drawPath(pLeft, paint);

      final pRight = Path()
        ..moveTo(r.right, y)
        ..lineTo(r.right + size * 1.2, y - size * 0.8)
        ..lineTo(r.right + size * 2.4, y)
        ..lineTo(r.right + size * 1.2, y + size * 0.8)
        ..close();
      canvas.drawPath(pRight, paint);
    }
  }

  void _drawMadinahGuillocheBand(Canvas canvas, Rect outer, Rect inner, Color gold, Color emerald) {
    final ribbonPaint = Paint()
      ..color = gold.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    final dotPaint = Paint()
      ..color = emerald.withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    const double step = 12.0;

    // Horizontal (Atas & Bawah)
    for (double x = inner.left + 10; x < inner.right - 10; x += step) {
      final yTop = (outer.top + inner.top) / 2;
      final yBottom = (outer.bottom + inner.bottom) / 2;

      canvas.drawCircle(Offset(x, yTop), 1.3, dotPaint);
      canvas.drawCircle(Offset(x, yBottom), 1.3, dotPaint);

      final pTop = Path()
        ..moveTo(x - 4, yTop)
        ..quadraticBezierTo(x, yTop - 2.5, x + 4, yTop)
        ..quadraticBezierTo(x, yTop + 2.5, x - 4, yTop);
      canvas.drawPath(pTop, ribbonPaint);

      final pBot = Path()
        ..moveTo(x - 4, yBottom)
        ..quadraticBezierTo(x, yBottom - 2.5, x + 4, yBottom)
        ..quadraticBezierTo(x, yBottom + 2.5, x - 4, yBottom);
      canvas.drawPath(pBot, ribbonPaint);
    }

    // Vertikal (Kiri & Kanan)
    for (double y = inner.top + 10; y < inner.bottom - 10; y += step) {
      final xLeft = (outer.left + inner.left) / 2;
      final xRight = (outer.right + inner.right) / 2;

      canvas.drawCircle(Offset(xLeft, y), 1.3, dotPaint);
      canvas.drawCircle(Offset(xRight, y), 1.3, dotPaint);

      final pLeft = Path()
        ..moveTo(xLeft, y - 4)
        ..quadraticBezierTo(xLeft - 2.5, y, xLeft, y + 4)
        ..quadraticBezierTo(xLeft + 2.5, y, xLeft, y - 4);
      canvas.drawPath(pLeft, ribbonPaint);

      final pRight = Path()
        ..moveTo(xRight, y - 4)
        ..quadraticBezierTo(xRight - 2.5, y, xRight, y + 4)
        ..quadraticBezierTo(xRight + 2.5, y, xRight, y - 4);
      canvas.drawPath(pRight, ribbonPaint);
    }
  }

  void _drawMadinahCornerPalmette(Canvas canvas, Offset outerCorner, Offset innerCorner, int idx, Color gold, Color emerald) {
    final center = Offset((outerCorner.dx + innerCorner.dx) / 2, (outerCorner.dy + innerCorner.dy) / 2);

    final fillPaint = Paint()
      ..color = emerald.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Roset 8 sudut bertingkat di sudut bingkai
    const double r = 5.5;
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final double a = i * (math.pi / 4);
      final double curR = i.isEven ? r : r * 0.52;
      final double px = center.dx + curR * math.cos(a);
      final double py = center.dy + curR * math.sin(a);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    // Sayap palmette melengkung keluar (Shamsah mekar ke sudut kertas)
    final dirX = outerCorner.dx < innerCorner.dx ? -1.0 : 1.0;
    final dirY = outerCorner.dy < innerCorner.dy ? -1.0 : 1.0;
    final palmetteTip = Offset(outerCorner.dx + dirX * 3.5, outerCorner.dy + dirY * 3.5);

    final leafPath = Path()
      ..moveTo(outerCorner.dx, outerCorner.dy)
      ..quadraticBezierTo(outerCorner.dx + dirX * 1.5, outerCorner.dy + dirY * 3.5, palmetteTip.dx, palmetteTip.dy)
      ..quadraticBezierTo(outerCorner.dx + dirX * 3.5, outerCorner.dy + dirY * 1.5, outerCorner.dx, outerCorner.dy);
    canvas.drawPath(leafPath, fillPaint);
    canvas.drawPath(leafPath, strokePaint..strokeWidth = 0.8);
  }

  void _drawGrandMihrabArch(Canvas canvas, Rect outer, Rect inner, Color gold, Color emerald) {
    final midX = outer.center.dx;
    final topY = inner.top + 1;

    final archPath = Path()
      ..moveTo(midX - 55, topY)
      ..cubicTo(midX - 35, topY - 18, midX - 14, topY - 28, midX, topY - 32)
      ..cubicTo(midX + 14, topY - 28, midX + 35, topY - 18, midX + 55, topY)
      ..close();

    final fillPaint = Paint()
      ..color = emerald.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    canvas.drawPath(archPath, fillPaint);
    canvas.drawPath(archPath, strokePaint);

    // Kubah dalam berjenjang
    final innerArch = Path()
      ..moveTo(midX - 38, topY)
      ..cubicTo(midX - 24, topY - 12, midX - 10, topY - 20, midX, topY - 22)
      ..cubicTo(midX + 10, topY - 20, midX + 24, topY - 12, midX + 38, topY)
      ..close();
    canvas.drawPath(innerArch, strokePaint..strokeWidth = 0.9);
  }

  @override
  bool shouldRepaint(covariant MushafIslamicBorderPainter oldDelegate) {
    return oldDelegate.themeStr != themeStr ||
        oldDelegate.isSpecialFirstPages != isSpecialFirstPages ||
        oldDelegate.isRightPage != isRightPage;
  }
}

// ============================================================
// WIDGET: KONTEN SATU HALAMAN MUSHAF (1 - 604)
// ============================================================
class MushafSinglePageView extends StatefulWidget {
  final int pageNumber;
  final String themeStr;
  final String fontSize;
  final bool tajweedMode;
  final bool showNotebookLines;
  final bool isRightPage;
  final void Function(String key) onAyahTap;
  final Set<String> bookmarks;
  final String? lastReadKey;

  const MushafSinglePageView({
    super.key,
    required this.pageNumber,
    required this.themeStr,
    required this.fontSize,
    required this.tajweedMode,
    this.showNotebookLines = false,
    this.isRightPage = true,
    required this.onAyahTap,
    required this.bookmarks,
    this.lastReadKey,
  });

  @override
  State<MushafSinglePageView> createState() => _MushafSinglePageViewState();
}

class _MushafSinglePageViewState extends State<MushafSinglePageView> {
  late List<Map<String, dynamic>> _ayahs;
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void initState() {
    super.initState();
    _loadPageData();
  }

  @override
  void didUpdateWidget(covariant MushafSinglePageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageNumber != widget.pageNumber ||
        oldWidget.tajweedMode != widget.tajweedMode ||
        oldWidget.fontSize != widget.fontSize ||
        oldWidget.themeStr != widget.themeStr) {
      _loadPageData();
    }
  }

  void _loadPageData() {
    _ayahs = QuranCacheService.instance.getPageAyahs(widget.pageNumber);
    if (widget.tajweedMode) {
      _ensureTajweed();
    }
  }

  Future<void> _ensureTajweed() async {
    final surahs = _ayahs.map((a) => a['surah'] as int? ?? 0).toSet();
    for (final s in surahs) {
      if (s > 0 && !TajweedFetcher.instance.hasSurah(s)) {
        await TajweedFetcher.instance.ensureSurah(s);
        if (mounted) setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  double _getArFontSize(String size, [double? screenWidth]) {
    const map = {
      'S': 22.0,
      'M': 26.0,
      'L': 30.0,
      'XL': 35.0,
      'XXL': 41.0,
      'XXXL': 47.0,
    };
    final base = map[size] ?? 26.0;
    if (screenWidth == null) return base;
    final scale = (screenWidth / 390.0).clamp(0.84, 1.22);
    return (base * scale).clamp(18.0, 54.0);
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final tc = ThemeColors(widget.themeStr);
    final isSpecial = widget.pageNumber == 1 || widget.pageNumber == 2;

    // Warna kertas buku Al-Qur'an murni mengikuti tema
    final Color paperBg;
    if (widget.themeStr == 'dark') {
      paperBg = const Color(0xFF121820);
    } else if (widget.themeStr == 'sepia') {
      paperBg = const Color(0xFFF7F1E5);
    } else {
      // Light: Putih Bersih Murni
      paperBg = const Color(0xFFFFFFFF);
    }

    if (_ayahs.isEmpty) {
      return Container(
        color: paperBg,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final firstAyah = _ayahs.first;
    final int surahNum = firstAyah['surah'] as int;
    final int juzNum = firstAyah['juz'] as int? ?? 1;
    final String surahArabic = QuranCacheService.instance.getSurahArabicName(surahNum);
    final String surahLatin = QuranCacheService.instance.getSurahName(surahNum);

    return Container(
      color: paperBg,
      child: CustomPaint(
        painter: MushafIslamicBorderPainter(
          themeStr: widget.themeStr,
          isSpecialFirstPages: isSpecial,
          isRightPage: widget.isRightPage,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isSpecial ? 25 : 19,
            isSpecial ? 27 : 21,
            isSpecial ? 25 : 19,
            isSpecial ? 27 : 21,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. HEADER HALAMAN: Tajj (Nama Surah & Juz)
              _buildPageHeader(tc, surahArabic, surahLatin, juzNum),
              const SizedBox(height: 5),

              // 2. KONTEN AYAT-AYAT DALAM HALAMAN
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: _buildPageTextContent(tc),
                  ),
                ),
              ),

              const SizedBox(height: 5),
              // 3. FOOTER HALAMAN: Khitām (Nomor Halaman Berornamen Madinah)
              _buildPageFooter(tc),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageHeader(ThemeColors tc, String surahArabic, String surahLatin, int juz) {
    final gold = widget.themeStr == 'dark' ? const Color(0xFFE2BF65) : const Color(0xFFBFA054);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: gold.withValues(alpha: 0.35), width: 0.8),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Juz $juz',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFamily: 'Poppins',
              color: tc.tx2.withValues(alpha: 0.85),
            ),
          ),
          Icon(Icons.stars_rounded, size: 12, color: gold.withValues(alpha: 0.7)),
          Text(
            surahArabic.isNotEmpty ? surahArabic : surahLatin,
            style: TextStyle(
              fontSize: surahArabic.isNotEmpty ? 14 : 11,
              fontWeight: FontWeight.bold,
              fontFamily: surahArabic.isNotEmpty ? 'ScheherazadeNew' : 'Poppins',
              color: gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageFooter(ThemeColors tc) {
    final gold = widget.themeStr == 'dark' ? const Color(0xFFE2BF65) : const Color(0xFFBFA054);
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gold.withValues(alpha: 0.35), width: 0.8),
          color: gold.withValues(alpha: 0.08),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _arabicIndic(widget.pageNumber),
              style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: tc.arabicColor,
                height: 1.1,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '•  ${widget.pageNumber}  •',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: tc.tx3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageTextContent(ThemeColors tc) {
    final List<Widget> widgets = [];
    int? currentSurah;
    List<Map<String, dynamic>> currentBlockAyahs = [];

    void flushBlock() {
      if (currentBlockAyahs.isNotEmpty && currentSurah != null) {
        widgets.add(_buildSurahAyahsBlock(tc, currentSurah, List.from(currentBlockAyahs)));
        currentBlockAyahs.clear();
      }
    }

    for (final a in _ayahs) {
      final s = a['surah'] as int;
      if (currentSurah == null) {
        currentSurah = s;
      } else if (currentSurah != s) {
        flushBlock();
        currentSurah = s;
      }
      currentBlockAyahs.add(a);
    }
    flushBlock();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widgets,
    );
  }

  Widget _buildSurahAyahsBlock(ThemeColors tc, int surah, List<Map<String, dynamic>> ayahs) {
    final widgets = <Widget>[];
    final hasStart = ayahs.any((a) => a['ayah'] == 1);

    if (hasStart) {
      widgets.add(_buildSurahTitleBanner(tc, surah));
      if (surah != 9) {
        widgets.add(_buildBismillahBanner(tc));
      }
    }

    final spans = <InlineSpan>[];
    final baseColor = tc.tx1;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final baseFontSize = _getArFontSize(widget.fontSize, screenWidth);
    final paragraphAlign = (baseFontSize > 34.0 || screenWidth < 320.0)
        ? TextAlign.right
        : TextAlign.justify;

    for (int idx = 0; idx < ayahs.length; idx++) {
      final a = ayahs[idx];
      final sNum = a['surah'] as int;
      final aNum = a['ayah'] as int;
      final key = '$sNum:$aNum';

      final isBook = widget.bookmarks.contains(key);
      final isLast = widget.lastReadKey == key;

      final recognizer = TapGestureRecognizer()..onTap = () => widget.onAyahTap(key);
      _recognizers.add(recognizer);

      String textToRender = a['text'] ?? '';
      if (sNum != 1 && sNum != 9 && aNum == 1) {
        final split = _splitBismillah(textToRender, sNum, aNum);
        textToRender = split['rest'] ?? textToRender;
      }

      final isDark = widget.themeStr == 'dark';
      final isSepia = widget.themeStr == 'sepia';
      final bgHighlight = isLast
          ? (isDark ? const Color(0xFF1E3A4C) : const Color(0xFFD0E3F0))
          : (isBook
              ? (isDark
                  ? const Color(0xFF3D3416)
                  : isSepia
                      ? const Color(0xFFF6E89E)
                      : const Color(0xFFFFF176).withValues(alpha: 0.45))
              : null);

      final textColor = bgHighlight != null
          ? (isDark ? const Color(0xFFFFF8E1) : const Color(0xFF0D1117))
          : baseColor;

      final medallionColor = bgHighlight != null
          ? (isDark
              ? (isLast ? const Color(0xFF64B5F6) : const Color(0xFFFFD54F))
              : const Color(0xFF0D1117))
          : tc.arabicColor;

      final baseTextStyle = TextStyle(
        fontFamily: 'ScheherazadeNew',
        fontSize: baseFontSize,
        height: 2.3,
        color: textColor,
        backgroundColor: bgHighlight,
      );

      final tajweedText = widget.tajweedMode
          ? TajweedFetcher.instance.getAyahTagged(sNum, aNum)
          : null;

      if (tajweedText != null) {
        spans.addAll(_tajweedSpans(tajweedText, baseTextStyle, recognizer));
      } else {
        spans.add(TextSpan(
          text: _cleanText(textToRender),
          recognizer: recognizer,
          style: baseTextStyle,
        ));
      }

      // Penanda akhir ayat elegan (U+06DD + angka Arab-Indic) dalam TextSpan murni
      spans.add(TextSpan(
        text: '\u00A0\u06DD${_arabicIndic(aNum)}',
        recognizer: recognizer,
        style: baseTextStyle.copyWith(
          color: medallionColor,
          fontWeight: FontWeight.w500,
        ),
      ));
      if (idx < ayahs.length - 1) {
        spans.add(TextSpan(
          text: ' ',
          style: baseTextStyle.copyWith(backgroundColor: null),
        ));
      }
    }

    widgets.add(
      MushafNotebookLines(
        enabled: widget.showNotebookLines,
        color: notebookLineColorForTheme(widget.themeStr),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: RichText(
              text: TextSpan(children: spans),
              textAlign: paragraphAlign,
              textDirection: TextDirection.rtl,
              softWrap: true,
            ),
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widgets,
    );
  }

  Widget _buildSurahTitleBanner(ThemeColors tc, int surah) {
    final arabic = QuranCacheService.instance.getSurahArabicName(surah);
    final latin = QuranCacheService.instance.getSurahName(surah);
    final gold = widget.themeStr == 'dark' ? const Color(0xFFE2BF65) : const Color(0xFFBFA054);
    const emerald = Color(0xFF1E5E44);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            gold.withValues(alpha: 0.12),
            emerald.withValues(alpha: 0.16),
            gold.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: gold.withValues(alpha: 0.6), width: 1.2),
      ),
      child: Column(
        children: [
          Text(
            arabic.isNotEmpty ? arabic : latin,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'ScheherazadeNew',
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: tc.arabicColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            latin,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: tc.tx2,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBismillahBanner(ThemeColors tc) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      alignment: Alignment.center,
      child: Text(
        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'ScheherazadeNew',
          fontSize: _getArFontSize(widget.fontSize, screenWidth) * 0.9,
          fontWeight: FontWeight.bold,
          color: tc.arabicColor,
          height: 1.8,
        ),
      ),
    );
  }
}

// ============================================================
// WIDGET: REAL-TIME INTERACTIVE PAPER CURL & BOOK FLIPPER
// ============================================================
class RealPageCurlFlipper extends StatefulWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;
  final Widget Function(BuildContext context, int page, bool isRight) pageBuilder;
  final bool isLandscape;
  final String themeStr;

  const RealPageCurlFlipper({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
    required this.pageBuilder,
    required this.isLandscape,
    required this.themeStr,
  });

  @override
  State<RealPageCurlFlipper> createState() => RealPageCurlFlipperState();
}

class RealPageCurlFlipperState extends State<RealPageCurlFlipper>
    with SingleTickerProviderStateMixin {
  late AnimationController _curlController;
  late Animation<double> _curlAnimation;

  // 1 = narik dari kanan ke kiri (buka hal berikutnya)
  // -1 = narik dari kiri ke kanan (buka hal sebelumnya)
  int _curlDirection = 0;
  double _currentProgress = 0.0;
  bool _isDragging = false;
  double _dragStartX = 0.0;

  @override
  void initState() {
    super.initState();
    _curlController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _curlAnimation = CurvedAnimation(
      parent: _curlController,
      curve: Curves.easeOutCubic,
    );
    _curlController.addListener(() {
      setState(() {
        _currentProgress = _curlAnimation.value;
      });
    });
    _curlController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (_curlDirection == 1) {
          final step = widget.isLandscape ? 2 : 1;
          final nextPage = (widget.currentPage + step).clamp(1, widget.totalPages);
          widget.onPageChanged(nextPage);
        } else if (_curlDirection == -1) {
          final step = widget.isLandscape ? 2 : 1;
          final prevPage = (widget.currentPage - step).clamp(1, widget.totalPages);
          widget.onPageChanged(prevPage);
        }
        _resetCurl();
      } else if (status == AnimationStatus.dismissed) {
        _resetCurl();
      }
    });
  }

  void _resetCurl() {
    setState(() {
      _curlDirection = 0;
      _currentProgress = 0.0;
      _isDragging = false;
      _curlController.reset();
    });
  }

  @override
  void dispose() {
    _curlController.dispose();
    super.dispose();
  }

  void flipNext() {
    if (_curlController.isAnimating) return;
    if (widget.currentPage >= widget.totalPages) return;
    setState(() {
      _curlDirection = 1;
    });
    _curlController.forward(from: 0.0);
  }

  void flipPrev() {
    if (_curlController.isAnimating) return;
    if (widget.currentPage <= 1) return;
    setState(() {
      _curlDirection = -1;
    });
    _curlController.forward(from: 0.0);
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    if (_curlController.isAnimating) return;
    _isDragging = true;
    _dragStartX = details.globalPosition.dx;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;
    final screenWidth = MediaQuery.of(context).size.width;
    final totalDelta = details.globalPosition.dx - _dragStartX;

    // Al-Qur'an / Buku Arab (RTL):
    // Tarik dari KIRI ke KANAN (delta > 0) -> Buka lembar halaman LEBIH TINGGI (Next Page)
    // Tarik dari KANAN ke KIRI (delta < 0) -> Buka lembar halaman LEBIH RENDAH (Prev Page)
    if (_curlDirection == 0) {
      if (totalDelta > 15 && widget.currentPage < widget.totalPages) {
        setState(() {
          _curlDirection = 1;
        });
      } else if (totalDelta < -15 && widget.currentPage > 1) {
        setState(() {
          _curlDirection = -1;
        });
      }
    }

    if (_curlDirection == 1) {
      // Tarik dari kiri ke kanan (delta positif): progress 0.0 -> 1.0
      final progress = (totalDelta / (screenWidth * 0.85)).clamp(0.0, 1.0);
      setState(() {
        _currentProgress = progress;
      });
    } else if (_curlDirection == -1) {
      // Tarik dari kanan ke kiri (delta negatif): progress 0.0 -> 1.0
      final progress = ((-totalDelta) / (screenWidth * 0.85)).clamp(0.0, 1.0);
      setState(() {
        _currentProgress = progress;
      });
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    _isDragging = false;
    final velocity = details.primaryVelocity ?? 0.0;

    if (_curlDirection == 1) {
      // Menuju halaman lebih tinggi (tarik ke kanan)
      final bool flingForward = velocity > 300;
      final bool flingBack = velocity < -300;
      final bool shouldComplete = flingForward || (_currentProgress > 0.35 && !flingBack);
      if (shouldComplete) {
        _curlController.forward(from: _currentProgress);
      } else {
        _curlController.reverse(from: _currentProgress);
      }
    } else if (_curlDirection == -1) {
      // Menuju halaman lebih rendah (tarik ke kiri)
      final bool flingForward = velocity < -300;
      final bool flingBack = velocity > 300;
      final bool shouldComplete = flingForward || (_currentProgress > 0.35 && !flingBack);
      if (shouldComplete) {
        _curlController.forward(from: _currentProgress);
      } else {
        _curlController.reverse(from: _currentProgress);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onHorizontalDragStart,
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: widget.isLandscape ? _buildLandscapeLayout() : _buildPortraitLayout(),
    );
  }

  // =====================================
  // REAL-TIME ORGANIC PAPER CURL PORTRAIT
  // =====================================
  Widget _buildPortraitLayout() {
    final current = widget.currentPage;
    final next = (current + 1).clamp(1, widget.totalPages);
    final prev = (current - 1).clamp(1, widget.totalPages);

    if (_curlDirection == 0) {
      return widget.pageBuilder(context, current, true);
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final p = _currentProgress;

    // 1. MEMBUKA KE HALAMAN LEBIH TINGGI (Arab: Tarik dari KIRI ke KANAN)
    if (_curlDirection == 1) {
      final double foldX = screenWidth * p;
      // Kelengkungan alami tarikan jari di tengah lembaran (organik, bukan kaku)
      final double bulge = math.sin(p * math.pi) * 16.0;

      return Stack(
        fit: StackFit.expand,
        children: [
          // A. Halaman berikutnya yang tersingkap di bawah (di sebelah kiri lipatan)
          widget.pageBuilder(context, next, true),

          // B. Halaman saat ini yang belum terbalik (di sebelah kanan garis lengkung)
          ClipPath(
            clipper: _CurvedFoldClipper(foldX: foldX, bulge: bulge, keepRight: true),
            child: widget.pageBuilder(context, current, true),
          ),

          // C. BORDER BATIK ARAB & BAYANGAN GRADASI ABU-ABU DI SEPANJANG LIPATAN
          CustomPaint(
            size: Size.infinite,
            painter: _MovingCurlBorderPainter(
              foldX: foldX,
              bulge: bulge,
              isForward: true,
              progress: p,
              themeStr: widget.themeStr,
            ),
          ),
        ],
      );
    }

    // 2. MEMBUKA KE HALAMAN LEBIH RENDAH (Arab: Tarik dari KANAN ke KIRI)
    final double foldX = screenWidth * (1.0 - p);
    final double bulge = -math.sin(p * math.pi) * 16.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        // A. Halaman sebelumnya yang tersingkap di bawah (di sebelah kanan lipatan)
        widget.pageBuilder(context, prev, true),

        // B. Halaman saat ini yang belum terbalik (di sebelah kiri garis lengkung)
        ClipPath(
          clipper: _CurvedFoldClipper(foldX: foldX, bulge: bulge, keepRight: false),
          child: widget.pageBuilder(context, current, true),
        ),

        // C. BORDER BATIK ARAB & BAYANGAN GRADASI ABU-ABU DI SEPANJANG LIPATAN
        CustomPaint(
          size: Size.infinite,
          painter: _MovingCurlBorderPainter(
            foldX: foldX,
            bulge: bulge,
            isForward: false,
            progress: p,
            themeStr: widget.themeStr,
          ),
        ),
      ],
    );
  }

  // =====================================
  // REAL-TIME ORGANIC PAPER CURL LANDSCAPE (2 HALAMAN)
  // =====================================
  Widget _buildLandscapeLayout() {
    final curRight = widget.currentPage.isOdd ? widget.currentPage : widget.currentPage - 1;
    final curLeft = math.min(widget.totalPages, curRight + 1);

    final p = _currentProgress;
    final screenWidth = MediaQuery.of(context).size.width;
    final halfWidth = screenWidth / 2;

    return Row(
      children: [
        // =====================================
        // HALAMAN KIRI (Genap)
        // =====================================
        Expanded(
          child: _curlDirection == 1
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    // A. Halaman genap berikutnya di dasar
                    widget.pageBuilder(
                      context,
                      math.min(widget.totalPages, curLeft + 2),
                      false,
                    ),

                    // B. Lembaran kiri yang melipat
                    ClipPath(
                      clipper: _CurvedFoldClipper(
                        foldX: halfWidth * p,
                        bulge: math.sin(p * math.pi) * 12.0,
                        keepRight: true,
                      ),
                      child: widget.pageBuilder(context, curLeft, false),
                    ),

                    // C. Border batik Arab & gradasi abu-abu di sepanjang lipatan
                    CustomPaint(
                      size: Size.infinite,
                      painter: _MovingCurlBorderPainter(
                        foldX: halfWidth * p,
                        bulge: math.sin(p * math.pi) * 12.0,
                        isForward: true,
                        progress: p,
                        themeStr: widget.themeStr,
                      ),
                    ),
                  ],
                )
              : _curlDirection == -1
                  ? widget.pageBuilder(
                      context,
                      p > 0.5 ? math.max(1, curLeft - 2) : curLeft,
                      false,
                    )
                  : widget.pageBuilder(context, curLeft, false),
        ),

        // =====================================
        // LEKUKAN JILID TENGAH BUKU (SPINE SHADOW)
        // =====================================
        Container(
          width: 24,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withValues(alpha: 0.25),
                Colors.black.withValues(alpha: 0.05),
                Colors.black.withValues(alpha: 0.0),
                Colors.black.withValues(alpha: 0.05),
                Colors.black.withValues(alpha: 0.25),
              ],
            ),
          ),
        ),

        // =====================================
        // HALAMAN KANAN (Ganjil)
        // =====================================
        Expanded(
          child: _curlDirection == -1
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    // A. Halaman ganjil sebelumnya di dasar
                    widget.pageBuilder(
                      context,
                      math.max(1, curRight - 2),
                      true,
                    ),

                    // B. Lembaran kanan yang melipat
                    ClipPath(
                      clipper: _CurvedFoldClipper(
                        foldX: halfWidth * (1.0 - p),
                        bulge: -math.sin(p * math.pi) * 12.0,
                        keepRight: false,
                      ),
                      child: widget.pageBuilder(context, curRight, true),
                    ),

                    // C. Border batik Arab & gradasi abu-abu di sepanjang lipatan
                    CustomPaint(
                      size: Size.infinite,
                      painter: _MovingCurlBorderPainter(
                        foldX: halfWidth * (1.0 - p),
                        bulge: -math.sin(p * math.pi) * 12.0,
                        isForward: false,
                        progress: p,
                        themeStr: widget.themeStr,
                      ),
                    ),
                  ],
                )
              : _curlDirection == 1
                  ? widget.pageBuilder(
                      context,
                      p > 0.5 ? math.min(widget.totalPages, curRight + 2) : curRight,
                      true,
                    )
                  : widget.pageBuilder(context, curRight, true),
        ),
      ],
    );
  }
}

// ============================================================
// CLIPPER: GARIS LIPATAN KERTAS LENGKUNG ALAMI (ORGANIC FOLD)
// ============================================================
class _CurvedFoldClipper extends CustomClipper<Path> {
  final double foldX;
  final double bulge;
  final bool keepRight;

  _CurvedFoldClipper({
    required this.foldX,
    required this.bulge,
    required this.keepRight,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final midY = size.height / 2;
    final peakX = foldX + bulge;

    if (keepRight) {
      path.moveTo(foldX, 0);
      path.quadraticBezierTo(peakX, midY, foldX, size.height);
      path.lineTo(size.width, size.height);
      path.lineTo(size.width, 0);
      path.close();
    } else {
      path.moveTo(0, 0);
      path.lineTo(foldX, 0);
      path.quadraticBezierTo(peakX, midY, foldX, size.height);
      path.lineTo(0, size.height);
      path.close();
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _CurvedFoldClipper oldClipper) {
    return oldClipper.foldX != foldX ||
        oldClipper.bulge != bulge ||
        oldClipper.keepRight != keepRight;
  }
}

// ============================================================
// PAINTER: BORDER BATIK ARAB & BAYANGAN GRADASI ABU-ABU LIPATAN
// ============================================================
class _MovingCurlBorderPainter extends CustomPainter {
  final double foldX;
  final double bulge;
  final bool isForward;
  final double progress;
  final String themeStr;

  _MovingCurlBorderPainter({
    required this.foldX,
    required this.bulge,
    required this.isForward,
    required this.progress,
    required this.themeStr,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    final Color goldPrimary;
    final Color goldSecondary;
    final Color emeraldAccent;

    if (themeStr == 'dark') {
      goldPrimary = const Color(0xFFE2BF65);
      goldSecondary = const Color(0xFFAA8634);
      emeraldAccent = const Color(0xFF2E7259);
    } else if (themeStr == 'sepia') {
      goldPrimary = const Color(0xFFB88938);
      goldSecondary = const Color(0xFF865D20);
      emeraldAccent = const Color(0xFF2F5943);
    } else {
      goldPrimary = const Color(0xFFBFA054);
      goldSecondary = const Color(0xFF8C7030);
      emeraldAccent = const Color(0xFF1E5E44);
    }

    final midY = size.height / 2;
    final peakX = foldX + bulge;

    // 1. Path garis lipatan lengkung
    final foldPath = Path()
      ..moveTo(foldX, 0)
      ..quadraticBezierTo(peakX, midY, foldX, size.height);

    // 2. Bayangan Jatuh Abu-abu Gradasi (Drop Shadow)
    final shadowWidth = math.min(65.0, (size.width * 0.25).clamp(35.0, 75.0));
    final Path shadowPath;
    final Paint shadowPaint;

    if (isForward) {
      shadowPath = Path()
        ..moveTo(foldX - shadowWidth, 0)
        ..quadraticBezierTo(peakX - shadowWidth, midY, foldX - shadowWidth, size.height)
        ..lineTo(foldX, size.height)
        ..quadraticBezierTo(peakX, midY, foldX, 0)
        ..close();

      shadowPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(foldX - shadowWidth, 0),
          Offset(foldX, 0),
          [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.38 * (1.0 - progress * 0.25)),
          ],
        );
    } else {
      shadowPath = Path()
        ..moveTo(foldX, 0)
        ..quadraticBezierTo(peakX, midY, foldX, size.height)
        ..lineTo(foldX + shadowWidth, size.height)
        ..quadraticBezierTo(peakX + shadowWidth, midY, foldX + shadowWidth, 0)
        ..close();

      shadowPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(foldX, 0),
          Offset(foldX + shadowWidth, 0),
          [
            Colors.black.withValues(alpha: 0.38 * (1.0 - progress * 0.25)),
            Colors.transparent,
          ],
        );
    }
    canvas.drawPath(shadowPath, shadowPaint);

    // 3. Silinder Lengkungan Kertas (Cylinder Curl Ridge Shading)
    const curlWidth = 26.0;
    final curlPath = Path()
      ..moveTo(foldX - curlWidth, 0)
      ..quadraticBezierTo(peakX - curlWidth, midY, foldX - curlWidth, size.height)
      ..lineTo(foldX + curlWidth, size.height)
      ..quadraticBezierTo(peakX + curlWidth, midY, foldX + curlWidth, 0)
      ..close();

    final curlPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(foldX - curlWidth, 0),
        Offset(foldX + curlWidth, 0),
        [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: 0.45), // Kilau lengkungan kertas
          Colors.black.withValues(alpha: 0.20),
          Colors.transparent,
        ],
        const [0.0, 0.32, 0.50, 0.68, 1.0],
      );
    canvas.drawPath(curlPath, curlPaint);

    // 4. BORDER BATIK ARAB MADINAH DI SEPANJANG LIPATAN (Moving Border)
    // A. Garis Emas Ganda Berhias
    final strokeGoldOuter = Paint()
      ..color = goldPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(foldPath, strokeGoldOuter);

    // Garis dalam paralel berjarak 5px
    final innerOffset = isForward ? 5.0 : -5.0;
    final innerFoldPath = Path()
      ..moveTo(foldX + innerOffset, 0)
      ..quadraticBezierTo(peakX + innerOffset, midY, foldX + innerOffset, size.height);

    final strokeGoldInner = Paint()
      ..color = goldSecondary.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawPath(innerFoldPath, strokeGoldInner);

    // B. Ornamen Tashrifat (Gerigi Mahkota Emas) & Titik Zamrud di sepanjang kurva
    final tashrifatPaint = Paint()
      ..color = goldPrimary.withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;

    final dotPaint = Paint()
      ..color = emeraldAccent
      ..style = PaintingStyle.fill;

    const double step = 14.0;
    final double totalH = size.height;

    for (double y = 14.0; y < totalH - 14.0; y += step) {
      final double t = y / totalH;
      final double curX = (1 - t) * (1 - t) * foldX + 2 * (1 - t) * t * peakX + t * t * foldX;

      // Titik zamrud di antara garis ganda emas
      final double dotX = curX + innerOffset / 2;
      canvas.drawCircle(Offset(dotX, y), 1.5, dotPaint);

      // Ornamen gerigi mahkota emas (Tashrifat)
      final double dir = isForward ? -1.0 : 1.0;
      final pTash = Path()
        ..moveTo(curX, y - 3.5)
        ..lineTo(curX + dir * 4.5, y)
        ..lineTo(curX, y + 3.5)
        ..close();
      canvas.drawPath(pTash, tashrifatPaint);
    }

    // C. Kilau Tepian Fisik Kertas (Crisp Paper Edge Highlight)
    final edgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawPath(foldPath, edgePaint);
  }

  @override
  bool shouldRepaint(covariant _MovingCurlBorderPainter oldDelegate) {
    return oldDelegate.foldX != foldX ||
        oldDelegate.bulge != bulge ||
        oldDelegate.isForward != isForward ||
        oldDelegate.progress != progress ||
        oldDelegate.themeStr != themeStr;
  }
}

// ============================================================
// WIDGET UTAMA: MUSHAF BOOK PAGE SCREEN (FULLSCREEN + LANDSCAPE)
// ============================================================
class MushafBookPageScreen extends StatefulWidget {
  final int initialPage;
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;

  const MushafBookPageScreen({
    super.key,
    required this.initialPage,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
  });

  @override
  State<MushafBookPageScreen> createState() => _MushafBookPageScreenState();
}

class _MushafBookPageScreenState extends State<MushafBookPageScreen> {
  final GlobalKey<RealPageCurlFlipperState> _flipperKey = GlobalKey();
  late int _currentPage; // 1 to 604
  bool _isFullScreen = true;
  bool _showControls = false;
  Timer? _controlsHideTimer;

  bool _tajweedMode = false;
  bool _showNotebookLines = false;
  late String _themeStr;
  late String _fontSize;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, 604);
    _themeStr = widget.themeStr;
    _fontSize = widget.fontSize;

    // Membuka orientasi layar agar bisa Portrait dan Landscape
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Masuk ke Mode True Immersive Fullscreen
    _enableTrueFullScreen();
  }

  void _enableTrueFullScreen() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _isFullScreen = true;
  }

  void _disableTrueFullScreen() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _isFullScreen = false;
  }

  Set<String> _bookmarksForPage(int page) {
    final pageBookmarks = PreferencesService.instance.bookmarksPage;
    final Set<String> bm = {};
    for (final b in pageBookmarks) {
      final parts = b.split(':');
      if (parts.length >= 3 && int.tryParse(parts[0]) == page) {
        bm.add('${parts[1]}:${parts[2]}');
      }
    }
    return bm;
  }

  String? _lastReadKeyForPage(int page) {
    final lrPage = PreferencesService.instance.lastReadPage;
    if (lrPage != null && lrPage.page == page) {
      return '${lrPage.surah}:${lrPage.ayah}';
    }
    return null;
  }

  Future<void> _loadPrefs() async {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controlsHideTimer?.cancel();

    // Kembalikan orientasi layar ke portrait dan kembalikan system UI
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    super.dispose();
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    _controlsHideTimer?.cancel();
    if (_showControls) {
      _controlsHideTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && _showControls) {
          setState(() => _showControls = false);
        }
      });
    }
  }

  void _jumpToPage(int page) {
    final clamped = page.clamp(1, 604);
    setState(() {
      _currentPage = clamped;
    });
  }

  void _showJumpDialog() {
    final textController = TextEditingController(text: '$_currentPage');
    showDialog(
      context: context,
      builder: (ctx) {
        final tc = ThemeColors(_themeStr);
        return AlertDialog(
          backgroundColor: tc.bg1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Lompat ke Halaman',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: tc.tx1,
              fontFamily: 'Poppins',
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Masukkan nomor halaman (1 - 604):',
                style: TextStyle(fontSize: 12, color: tc.tx2, fontFamily: 'Poppins'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                keyboardType: TextInputType.number,
                autofocus: true,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: tc.tx1),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: tc.bg2,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Batal', style: TextStyle(color: tc.tx3)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tc.primaryBg,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                final val = int.tryParse(textController.text.trim());
                if (val != null && val >= 1 && val <= 604) {
                  Navigator.pop(ctx);
                  _jumpToPage(val);
                }
              },
              child: const Text('Buka', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleAyahTap(String key, [int? tappedPage]) async {
    final targetPage = tappedPage ?? _currentPage;
    final parts = key.split(':');
    final sNum = int.tryParse(parts[0]) ?? 0;
    final aNum = int.tryParse(parts[1]) ?? 0;
    final surahName = QuranCacheService.instance.getSurahName(sNum);
    final isBook = _bookmarksForPage(targetPage).contains(key);
    final tc = ThemeColors(_themeStr);

    await showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.menu_book_rounded, color: tc.primary),
              title: Text(
                '$surahName : Ayat $aNum • Halaman $targetPage',
                style: TextStyle(color: tc.tx1, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
              ),
            ),
            Divider(color: tc.bd, height: 1),
            ListTile(
              leading: Icon(Icons.translate, color: tc.primary),
              title: Text('Lihat Terjemahan', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showAyahTranslation(key, sNum, aNum, surahName, tc);
              },
            ),
            ListTile(
              leading: Icon(
                isBook ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded,
                color: tc.primary,
              ),
              title: Text(
                isBook ? 'Hapus dari bookmark' : 'Tambah ke bookmark',
                style: TextStyle(color: tc.tx1, fontFamily: 'Poppins'),
              ),
              onTap: () async {
                Navigator.pop(sheetCtx);
                await PreferencesService.instance.toggleBookmarkPage(targetPage, sNum, aNum);
                await _loadPrefs();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isBook
                        ? 'Dihapus dari Bookmark Pages (Hal. $targetPage)'
                        : 'Disimpan ke Bookmark Pages (Hal. $targetPage)'),
                    backgroundColor: tc.primaryBg,
                    duration: const Duration(milliseconds: 1500),
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.flag_rounded, color: tc.primary),
              title: Text('Tandai sebagai terakhir dibaca', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () async {
                Navigator.pop(sheetCtx);
                if (!mounted) return;

                final prev = PreferencesService.instance.lastReadPage;
                final prevLabel = prev != null
                    ? 'Hal. ${prev.page} • ${QuranCacheService.instance.getSurahName(prev.surah)} : Ayat ${prev.ayah}'
                    : null;

                final confirmed = await showIosGlassMarkReadConfirmDialog(
                  context: context,
                  themeStr: _themeStr,
                  scopeLabel: 'Pages',
                  targetLabel: 'Hal. $targetPage • $surahName : Ayat $aNum',
                  previousLabel: prevLabel,
                );
                if (!confirmed || !mounted) return;

                // Simpan HANYA ke database Pages (tidak menyentuh Surah maupun Juz)
                await PreferencesService.instance.saveLastReadPage(targetPage, sNum, aNum);
                await _loadPrefs();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Terakhir dibaca Pages ditandai: Hal. $targetPage • $surahName : Ayat $aNum'),
                    backgroundColor: tc.primaryBg,
                    duration: const Duration(milliseconds: 1800),
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.copy_rounded, color: tc.primary),
              title: Text('Salin Teks Ayat', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () async {
                Navigator.pop(sheetCtx);
                final ayahs = QuranCacheService.instance.getPageAyahs(targetPage);
                final target = ayahs.firstWhere(
                  (element) => element['surah'] == sNum && element['ayah'] == aNum,
                  orElse: () => {},
                );
                final txt = target['text'] as String? ?? '';
                await Clipboard.setData(ClipboardData(text: '$txt (QS $surahName: $aNum)'));
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Teks ayat berhasil disalin!')),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showAyahTranslation(String key, int s, int a, String surahName, ThemeColors tc) async {
    final lang = PreferencesService.instance.lang;
    final data = await QuranCacheService.instance.fetchAyah(s, a, lang);
    if (!mounted) return;
    if (data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat terjemahan')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        minChildSize: 0.35,
        expand: false,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: tc.bd,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                '$surahName : Ayat $a',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: tc.tx1,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                data.arab,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: 24,
                  height: 2.0,
                  color: tc.arabicColor,
                ),
              ),
              if (data.latin.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  data.latin,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: tc.tx2,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                data.tr,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  height: 1.6,
                  color: tc.tx1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors(_themeStr);
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    // Latar layar pembaca murni mengikuti warna tema default
    final Color screenBg;
    if (_themeStr == 'dark') {
      screenBg = const Color(0xFF0E1318);
    } else if (_themeStr == 'sepia') {
      screenBg = const Color(0xFFEFE8D8);
    } else {
      // Light: Putih Bersih Murni
      screenBg = const Color(0xFFFFFFFF);
    }

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        _disableTrueFullScreen();
      },
      child: Scaffold(
        backgroundColor: screenBg,
        body: GestureDetector(
          onTap: _toggleControls,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            children: [
              // AREA PEMBACA LEMBARAN MUSHAF (REAL-TIME PAPER CURL FLIPPER)
              Positioned.fill(
                child: RealPageCurlFlipper(
                  key: _flipperKey,
                  currentPage: _currentPage,
                  totalPages: 604,
                  isLandscape: isLandscape,
                  themeStr: _themeStr,
                  onPageChanged: (newPage) {
                    setState(() {
                      _currentPage = newPage;
                    });
                  },
                  pageBuilder: (context, pageNum, isRight) {
                    return MushafSinglePageView(
                      key: ValueKey('page_$pageNum'),
                      pageNumber: pageNum,
                      themeStr: _themeStr,
                      fontSize: _fontSize,
                      tajweedMode: _tajweedMode,
                      showNotebookLines: _showNotebookLines,
                      isRightPage: isRight,
                      bookmarks: _bookmarksForPage(pageNum),
                      lastReadKey: _lastReadKeyForPage(pageNum),
                      onAyahTap: (key) => _handleAyahTap(key, pageNum),
                    );
                  },
                ),
              ),

              // OVERLAY KONTROL ATAS (APP BAR)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                top: _showControls ? 0 : -90,
                left: 0,
                right: 0,
                child: _buildTopControlBar(tc),
              ),

              // OVERLAY KONTROL BAWAH (SLIDER & NAVIGASI)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                bottom: _showControls ? 0 : -130,
                left: 0,
                right: 0,
                child: _buildBottomControlBar(tc),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TOP CONTROL BAR
  // ==========================================
  Widget _buildTopControlBar(ThemeColors tc) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          color: const Color(0xDD1A4D3E),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 2,
            bottom: 4,
            left: 6,
            right: 8,
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 34),
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 2, right: 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Hal. $_currentPage / 604',
                        textAlign: TextAlign.left,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                initialValue: _fontSize,
                icon: const Icon(Icons.format_size, color: Colors.white, size: 18),
                tooltip: 'Ukuran Font',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 34),
                color: tc.bg2,
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: tc.bd.withValues(alpha: 0.2), width: 0.5),
                ),
                onSelected: (value) {
                  setState(() => _fontSize = value);
                  widget.onFontChange(value);
                },
                itemBuilder: (context) =>
                    ['S', 'M', 'L', 'XL', 'XXL', 'XXXL'].map((size) {
                  final active = size == _fontSize;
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
              ),
              IconButton(
                icon: Text(
                  'TJ',
                  style: TextStyle(
                    color: _tajweedMode ? const Color(0xFF7ECBA8) : Colors.white,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Poppins',
                    fontSize: 13,
                  ),
                ),
                tooltip: 'Mode Tajwid',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 34),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  setState(() => _tajweedMode = !_tajweedMode);
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.reorder_rounded,
                  size: 18,
                  color: _showNotebookLines ? const Color(0xFF7ECBA8) : Colors.white,
                ),
                tooltip: 'Garis',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 34),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  setState(() => _showNotebookLines = !_showNotebookLines);
                },
              ),
              IconButton(
                icon: Icon(
                  _isFullScreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                  color: Colors.white,
                  size: 19,
                ),
                tooltip: _isFullScreen ? 'Keluar Fullscreen' : 'Layar Penuh',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 34),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  if (_isFullScreen) {
                    _disableTrueFullScreen();
                  } else {
                    _enableTrueFullScreen();
                  }
                  setState(() {});
                },
              ),
              PopupMenuButton<String>(
                initialValue: _themeStr,
                icon: const Icon(Icons.palette_outlined, color: Colors.white, size: 18),
                tooltip: 'Tema',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 34),
                color: tc.bg2,
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: tc.bd.withValues(alpha: 0.2), width: 0.5),
                ),
                onSelected: (t) {
                  setState(() => _themeStr = t);
                  widget.onThemeChange(t);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'light', child: Text('Light')),
                  const PopupMenuItem(value: 'dark', child: Text('Dark')),
                  const PopupMenuItem(value: 'sepia', child: Text('Sepia')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // BOTTOM CONTROL BAR
  // ==========================================
  Widget _buildBottomControlBar(ThemeColors tc) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          color: const Color(0xDD1A4D3E),
          padding: EdgeInsets.only(
            top: 10,
            bottom: MediaQuery.of(context).padding.bottom + 10,
            left: 14,
            right: 14,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    '1',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12, fontFamily: 'Poppins'),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: const Color(0xFF7ECBA8),
                        inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
                        thumbColor: Colors.white,
                        overlayColor: const Color(0x337ECBA8),
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      ),
                      child: Slider(
                        value: _currentPage.toDouble(),
                        min: 1.0,
                        max: 604.0,
                        divisions: 603,
                        onChanged: (v) {
                          _jumpToPage(v.round());
                        },
                      ),
                    ),
                  ),
                  Text(
                    '604',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12, fontFamily: 'Poppins'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _currentPage > 1 ? () => _flipperKey.currentState?.flipPrev() : null,
                    icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 14),
                    label: const Text('Sebelumnya', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 12)),
                  ),
                  InkWell(
                    onTap: _showJumpDialog,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_rounded, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'Hal. $_currentPage',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins',
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _currentPage < 604 ? () => _flipperKey.currentState?.flipNext() : null,
                    icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14),
                    label: const Text('Berikutnya', style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color notebookLineColorForTheme(String themeStr) {
  if (themeStr == 'dark') {
    return const Color(0xFF7ECBA8).withValues(alpha: 0.28);
  } else if (themeStr == 'sepia') {
    return const Color(0xFF7A4F2E).withValues(alpha: 0.25);
  }
  return const Color(0xFF1A4A3A).withValues(alpha: 0.22);
}

/// Menggambar garis batas tepat di celah antarbaris teks berdasarkan posisi
/// layout `RenderParagraph` aktual (sehingga tidak pernah meleset/menabrak
/// huruf Arab maupun harakat pada ukuran font atau panjang surah apa pun).
class MushafNotebookLines extends SingleChildRenderObjectWidget {
  final bool enabled;
  final Color color;

  const MushafNotebookLines({
    super.key,
    required this.enabled,
    required this.color,
    required super.child,
  });

  @override
  RenderMushafNotebookLines createRenderObject(BuildContext context) {
    return RenderMushafNotebookLines(enabled: enabled, color: color);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderMushafNotebookLines renderObject,
  ) {
    renderObject
      ..enabled = enabled
      ..color = color;
  }
}

class _LineRange {
  double top;
  double bottom;
  _LineRange(this.top, this.bottom);
}

class RenderMushafNotebookLines extends RenderProxyBox {
  bool _enabled;
  Color _color;

  RenderMushafNotebookLines({
    required bool enabled,
    required Color color,
  })  : _enabled = enabled,
        _color = color;

  set enabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    markNeedsPaint();
  }

  set color(Color value) {
    if (_color == value) return;
    _color = value;
    markNeedsPaint();
  }

  RenderParagraph? _findRenderParagraph(RenderObject node) {
    if (node is RenderParagraph) return node;
    RenderParagraph? found;
    node.visitChildren((child) {
      found ??= _findRenderParagraph(child);
    });
    return found;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_enabled && child != null) {
      final paragraph = _findRenderParagraph(child!);
      if (paragraph != null && paragraph.hasSize) {
        final plainLen = paragraph.text.toPlainText().length;
        if (plainLen > 0) {
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: plainLen),
            boxHeightStyle: ui.BoxHeightStyle.tight,
          );
          if (boxes.isNotEmpty) {
            final lineRanges = <_LineRange>[];
            for (final b in boxes) {
              if (b.bottom <= b.top) continue;
              // Cari baris yang tumpang tindih secara vertikal dengan box ini.
              _LineRange? matched;
              final minH = b.bottom - b.top;
              for (int i = lineRanges.length - 1; i >= 0; i--) {
                final cur = lineRanges[i];
                final curH = cur.bottom - cur.top;
                final overlap = math.min(cur.bottom, b.bottom) - math.max(cur.top, b.top);
                if (overlap > math.min(curH, minH) * 0.25) {
                  matched = cur;
                  break;
                }
              }
              if (matched != null) {
                matched.top = math.min(matched.top, b.top);
                matched.bottom = math.max(matched.bottom, b.bottom);
              } else {
                lineRanges.add(_LineRange(b.top, b.bottom));
              }
            }
            lineRanges.sort((a, b) => a.top.compareTo(b.top));

            if (lineRanges.isNotEmpty) {
              final transform = paragraph.getTransformTo(this);
              final originY = MatrixUtils.transformPoint(transform, Offset.zero).dy;
              final paint = Paint()
                ..color = _color
                ..strokeWidth = 1.15;

              final ys = <double>[];
              double gapSum = 0;
              int gapCount = 0;

              for (int i = 0; i < lineRanges.length - 1; i++) {
                final curBottom = lineRanges[i].bottom;
                final nextTop = lineRanges[i + 1].top;
                final gap = nextTop - curBottom;
                if (gap > 0) {
                  gapSum += gap;
                  gapCount++;
                }
                ys.add((curBottom + nextTop) / 2.0);
              }

              final avgGap = gapCount > 0 ? (gapSum / gapCount) : 16.0;
              ys.add(lineRanges.last.bottom + (avgGap * 0.5).clamp(6.0, 22.0));

              for (final y in ys) {
                final drawY = offset.dy + originY + y;
                context.canvas.drawLine(
                  Offset(offset.dx, drawY),
                  Offset(offset.dx + size.width, drawY),
                  paint,
                );
              }
            }
          }
        }
      }
    }

    // Gambar teks & medali di atas garis agar garis selalu berada di belakang ayat.
    super.paint(context, offset);
  }
}
