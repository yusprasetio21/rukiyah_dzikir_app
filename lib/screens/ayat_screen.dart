// lib/screens/ayat_screen.dart
import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../data/app_data.dart';
import '../services/quran_cache_service.dart';
import '../services/preferences_service.dart';
import '../widgets/common_topbar.dart';
import 'audio_screen.dart';

class AyatScreen extends StatefulWidget {
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;

  const AyatScreen({
    super.key,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
  });

  @override
  State<AyatScreen> createState() => _AyatScreenState();
}

class _AyatScreenState extends State<AyatScreen> with SingleTickerProviderStateMixin {
  String _subTab = 'full';
  String _lang = 'id.indonesian';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _lang = PreferencesService.instance.lang;
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      final next = switch (_tabController.index) {
        0 => 'full',
        1 => 'terjemah',
        2 => 'audio',
        3 => 'about',
        _ => 'full',
      };
      if (next != _subTab) {
        setState(() => _subTab = next);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  ThemeColors get tc => ThemeColors(widget.themeStr);
  double get arSize => _arFontSize(widget.fontSize);
  double get trSize => _trFontSize(widget.fontSize);
  double get latSize => _latFontSize(widget.fontSize);

  static double _arFontSize(String s) =>
      const {'S': 24.0, 'M': 28.0, 'L': 32.0, 'XL': 38.0, 'XXL': 44.0, 'XXXL': 52.0}[s] ?? 28.0;
  static double _trFontSize(String s) =>
      const {'S': 13.0, 'M': 16.0, 'L': 19.0, 'XL': 22.0, 'XXL': 26.0, 'XXXL': 30.0}[s] ?? 16.0;
  static double _latFontSize(String s) =>
      const {'S': 12.0, 'M': 14.0, 'L': 17.0, 'XL': 20.0, 'XXL': 23.0, 'XXXL': 26.0}[s] ?? 14.0;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).viewPadding.top;
    final fsFactor = topInset == 0 ? 0.85 : 1.0;
    final tabLabels = _lang.startsWith('id')
      ? ['Ayat', 'Terjemah', 'Audio', 'Tentang']
      : _lang.startsWith('ms')
        ? ['Full', 'Translation', 'Audio', 'About']
        : ['Full', 'Translation', 'Audio', 'About'];

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverToBoxAdapter(
          child: CommonTopBar(
            title: "Ruqyah Syar'iyyah",
            subtitle: _getSubtitle(),
            themeStr: widget.themeStr,
            fontSize: widget.fontSize,
            onThemeChange: widget.onThemeChange,
            onFontChange: widget.onFontChange,
            extra: _subTab == 'terjemah' || _subTab == 'tentang'
                ? IconButton(
                    icon: const Icon(Icons.translate,
                        color: Colors.white, size: 20),
                    onPressed: _showLangSheet,
                    tooltip: 'Language',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  )
                : null,
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _SliverTabBarDelegate(
            topInset: topInset,
            child: Container(
              color: AppColors.g,
              // topInset ditambahkan di sini supaya saat header di atasnya
              // sudah tergulung habis, tab bar yang pinned tetap menyisakan
              // ruang aman untuk status bar (sinyal, baterai, jam).
              padding: EdgeInsets.fromLTRB(14, topInset, 14, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white.withOpacity(0.55),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12 * fsFactor,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 11 * fsFactor,
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: tabLabels[0]),
                    Tab(text: tabLabels[1]),
                    Tab(text: tabLabels[2]),
                    Tab(text: tabLabels[3]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        physics: const BouncingScrollPhysics(),
        children: [
          _AyatContent(
            tc: tc,
            arSize: arSize,
            data: kRuqyah,
            showOpening: true,
            isFull: true,
          ),
          _ArtiContent(
            tc: tc,
            arSize: arSize,
            trSize: trSize,
            latSize: latSize,
            lang: _lang,
          ),
          AudioScreen(
            themeStr: widget.themeStr,
            fontSize: widget.fontSize,
            onThemeChange: widget.onThemeChange,
            onFontChange: widget.onFontChange,
          ),
          _TentangRuqyah(
            tc: tc,
            lang: _lang,
          ),
        ],
      ),
    );
  }

  String _getSubtitle() {
    switch (_subTab) {
      case 'full':
        return 'Complete recitation';
      case 'terjemah':
        return _langName(_lang);
      case 'audio':
        return 'Audio';
      case 'tentang':
        return _langName(_lang);
      default:
        return 'Complete recitation';
    }
  }

  String _langName(String id) =>
      kLangs.firstWhere((l) => l['id'] == id,
          orElse: () => const {'name': 'Bahasa Indonesia'})['name']!;

  void _showLangSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _LangSheet(
        tc: tc,
        currentLang: _lang,
        onSelect: (id) {
          setState(() => _lang = id);
          PreferencesService.instance.saveLang(id);
          Navigator.pop(context);
        },
      ),
    );
  }
}

// ─── BISMILLAH HELPER ────────────────────────────────────────────────────────

const List<String> _ruqyahBismillahVariants = [
  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
  'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
  'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
];

String _stripArabicDiacritics(String s) =>
    s.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED\u0670]'), '');

/// Pisahkan Bismillah di awal ayat 1 untuk surah selain Al-Fatihah (1) dan At-Taubah (9),
/// sehingga pada Al-Baqarah ayat 1 hanya tersisa "الم" sedangkan Bismillah tampil terpisah.
String _stripLeadingBismillahArab(String text, int surah, int ayah) {
  if (surah == 1 || surah == 9 || ayah != 1) return text;
  final trimmed = text.trim();

  for (final b in _ruqyahBismillahVariants) {
    if (trimmed.startsWith(b)) {
      final rest = trimmed.substring(b.length).trim();
      return rest.isNotEmpty ? rest : trimmed;
    }
  }

  final strippedText = _stripArabicDiacritics(trimmed);
  for (final b in _ruqyahBismillahVariants) {
    final strippedB = _stripArabicDiacritics(b);
    if (strippedText.startsWith(strippedB)) {
      final words = trimmed.split(RegExp(r'\s+'));
      if (words.length > 4) {
        final firstFour = words.sublist(0, 4).join(' ');
        if (_stripArabicDiacritics(firstFour) == strippedB) {
          return words.sublist(4).join(' ').trim();
        }
      }
    }
  }

  final words = trimmed.split(RegExp(r'\s+'));
  if (words.length > 4) {
    final firstWord = words[0];
    if (firstWord.contains('بسم') ||
        firstWord.contains('بِسْم') ||
        firstWord.contains('بِسۡم')) {
      return words.sublist(4).join(' ').trim();
    }
  }

  return text;
}

Widget _buildSeparateBismillahBox(ThemeColors tc, double arSize) {
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
    decoration: BoxDecoration(
      color: tc.bg2.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(10),
      border: Border(
        bottom: BorderSide(color: tc.primary.withValues(alpha: 0.25), width: 1.5),
      ),
    ),
    child: Column(
      children: [
        Text(
          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
          style: TextStyle(
            fontFamily: 'ScheherazadeNew',
            fontSize: arSize * 0.92,
            fontWeight: FontWeight.w700,
            color: tc.primary,
            height: 2.0,
          ),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Container(
          height: 1,
          color: tc.primary.withValues(alpha: 0.16),
          margin: const EdgeInsets.symmetric(horizontal: 20),
        ),
        const SizedBox(height: 2),
        Text(
          'Bismillāhir Raḥmānir Raḥīm',
          style: TextStyle(
            fontSize: arSize * 0.35,
            fontWeight: FontWeight.w400,
            color: tc.tx3,
            fontFamily: 'Poppins',
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

// ─── AYAT CONTENT ────────────────────────────────────────────────────────────

class _AyatContent extends StatelessWidget {
  final ThemeColors tc;
  final double arSize;
  final List<Map<String, dynamic>> data;
  final bool showOpening;
  final bool isFull;

  const _AyatContent({
    required this.tc,
    required this.arSize,
    required this.data,
    required this.showOpening,
    this.isFull = false,
  });

  @override
  Widget build(BuildContext context) {
    final totalCount = (showOpening ? 1 : 0) + data.length + (isFull ? 1 : 0);
    return Container(
      color: tc.bg3,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 28),
        cacheExtent: 1400,
        itemCount: totalCount,
        itemBuilder: (_, idx) {
          int cursor = idx;
          if (showOpening) {
            if (cursor == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _openingCard(),
              );
            }
            cursor -= 1;
          }
          if (cursor < data.length) {
            final item = data[cursor];
            return _RuqyahCard(
              key: ValueKey('ruqyah_${item['no']}_${item['surah']}_${item['from']}'),
              item: item,
              tc: tc,
              arSize: arSize,
            );
          }
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _buildDoaSection(),
          );
        },
      ),
    );
  }

  Widget _openingCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd),
      ),
      child: Text(
        kAudzubillah,
        style: TextStyle(
          fontFamily: 'ScheherazadeNew',
          fontSize: arSize * 0.92,
          fontWeight: FontWeight.w700,
          color: tc.arabicColor,
          height: 2.2,
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
      ),
    );
  }

  Widget _buildDoaSection() {
    return Column(
      children: kDoaRuqyah.map((doa) {
        final no = doa['no'] ?? 0;
        final name = doa['name'] ?? 'Doa Ruqyah';
        final arab = doa['arab'] ?? '';
        final source = doa['source'] ?? '';

        return _DoaCard(
          no: no as int,
          name: name as String,
          arab: arab as String,
          source: source as String,
        );
      }).toList(),
    );
  }

  Widget _DoaCard({required int no, required String name, required String arab, required String source}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: tc.primary.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tc.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$no',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tc.primary,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tc.tx1,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (source.isNotEmpty) ...[
            Text(
              source,
              style: TextStyle(
                fontSize: 10,
                color: tc.tx3,
                fontFamily: 'Poppins',
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (arab.isNotEmpty) ...[
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                arab,
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: arSize * 0.85,
                  fontWeight: FontWeight.w600,
                  color: tc.arabicColor,
                  height: 2.2,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RuqyahCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final ThemeColors tc;
  final double arSize;

  const _RuqyahCard({
    super.key,
    required this.item,
    required this.tc,
    required this.arSize,
  });

  @override
  State<_RuqyahCard> createState() => _RuqyahCardState();
}

class _RuqyahCardState extends State<_RuqyahCard>
    with AutomaticKeepAliveClientMixin {
  List<Map<String, String>>? _ayahs;
  bool _loading = true;

  @override
  bool get wantKeepAlive => true;

  bool get _shouldShowSeparateBismillah {
    final surah = widget.item['surah'] as int;
    final from = widget.item['from'] as int;
    return surah != 1 && surah != 9 && from == 1;
  }

  @override
  void initState() {
    super.initState();
    if (!_tryLoadSync()) {
      _loadAsync();
    }
  }

  bool _tryLoadSync() {
    final item = widget.item;
    final surah = item['surah'] as int;
    final from = item['from'] as int;
    final to = item['to'] as int;

    final List<Map<String, String>> result = [];
    for (int a = from; a <= to; a++) {
      final arab = QuranCacheService.instance.getOfflineArab(surah, a);
      if (arab == null) return false;
      result.add({
        'num': toArabicNumeral(a),
        'arab': _stripLeadingBismillahArab(arab, surah, a),
      });
    }
    _ayahs = result;
    _loading = false;
    return true;
  }

  Future<void> _loadAsync() async {
    final item = widget.item;
    final surah = item['surah'] as int;
    final from = item['from'] as int;
    final to = item['to'] as int;

    final List<Map<String, String>> result = [];
    for (int a = from; a <= to; a++) {
      final offlineArab = QuranCacheService.instance.getOfflineArab(surah, a);
      if (offlineArab != null) {
        result.add({
          'num': toArabicNumeral(a),
          'arab': _stripLeadingBismillahArab(offlineArab, surah, a),
        });
        continue;
      }
      final data = await QuranCacheService.instance
          .fetchAyah(surah, a, 'id.indonesian');
      if (data != null) {
        result.add({
          'num': toArabicNumeral(a),
          'arab': _stripLeadingBismillahArab(data.arab, surah, a),
        });
      }
    }
    if (mounted) {
      setState(() {
        _ayahs = result;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final item = widget.item;
    final tc = widget.tc;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tc.bd, width: 0.5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tc.gl,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Center(
                    child: Text(
                      '${item['no']}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: tc.primary,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['name'] ?? '',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: tc.tx1)),
                      Text(item['ref'] ?? '',
                          style: TextStyle(
                              fontSize: 11, color: tc.tx2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: _loading
                ? Center(
                    child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tc.primary,
                      ),
                    ),
                  ))
                : _buildArabicText(),
          ),
        ],
      ),
    );
  }

  Widget _buildArabicText() {
    final tc = widget.tc;
    if (_ayahs == null || _ayahs!.isEmpty) {
      return Text('Gagal memuat',
          style: TextStyle(fontSize: 11, color: tc.tx3));
    }

    final spans = <InlineSpan>[];

    // Show ayahs
    for (int i = 0; i < _ayahs!.length; i++) {
      final a = _ayahs![i];
      if (i > 0) spans.add(const TextSpan(text: ' '));
      spans.add(TextSpan(
        text: a['arab'],
        style: TextStyle(
          fontFamily: 'ScheherazadeNew',
          fontSize: widget.arSize,
          height: 2.5,
          color: tc.tx1,
        ),
      ));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: tc.primaryBg,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              a['num']!,
              style: const TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: 10,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_shouldShowSeparateBismillah)
          _buildSeparateBismillahBox(tc, widget.arSize),
        Directionality(
          textDirection: TextDirection.rtl,
          child: Text.rich(TextSpan(children: spans)),
        ),
      ],
    );
  }
}

// ─── ARTI CONTENT ────────────────────────────────────────────────────────────

class _ArtiContent extends StatelessWidget {
  final ThemeColors tc;
  final double arSize, trSize, latSize;
  final String lang;

  const _ArtiContent({
    required this.tc,
    required this.arSize,
    required this.trSize,
    required this.latSize,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    // 1 pembuka + kRuqyah + 1 doa section
    final totalCount = 1 + kRuqyah.length + 1;
    return Container(
      color: tc.bg3,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 28),
        cacheExtent: 1400,
        itemCount: totalCount,
        itemBuilder: (_, idx) {
          if (idx == 0) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              decoration: BoxDecoration(
                color: tc.bg1,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tc.bd),
              ),
              child: Text(
                kAudzubillah,
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: arSize * 0.92,
                  fontWeight: FontWeight.w700,
                  color: tc.arabicColor,
                  height: 2.2,
                ),
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
              ),
            );
          }
          final ruqyahIdx = idx - 1;
          if (ruqyahIdx < kRuqyah.length) {
            final item = kRuqyah[ruqyahIdx];
            return _ArtiCard(
              key: ValueKey('arti_${item['no']}_${item['surah']}_${item['from']}'),
              item: item,
              tc: tc,
              arSize: arSize,
              trSize: trSize,
              latSize: latSize,
              lang: lang,
            );
          }
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _buildDoaTranslationSection(),
          );
        },
      ),
    );
  }

  Widget _buildDoaTranslationSection() {
    return Column(
      children: kDoaRuqyah.map((doa) {
        final no = doa['no'] ?? 0;
        final name = doa['name'] ?? 'Doa Ruqyah';
        final arab = doa['arab'] ?? '';
        final latin = doa['latin'] ?? '';
        final tr = doa['tr'] ?? '';

        return _DoaTranslationCard(
          no: no as int,
          name: name as String,
          arab: arab as String,
          latin: latin as String,
          tr: tr as String,
          tc: tc,
          arSize: arSize,
          trSize: trSize,
          latSize: latSize,
        );
      }).toList(),
    );
  }
}

class _DoaTranslationCard extends StatelessWidget {
  final int no;
  final String name;
  final String arab;
  final String latin;
  final String tr;
  final ThemeColors tc;
  final double arSize;
  final double trSize;
  final double latSize;

  const _DoaTranslationCard({
    required this.no,
    required this.name,
    required this.arab,
    required this.latin,
    required this.tr,
    required this.tc,
    required this.arSize,
    required this.trSize,
    required this.latSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: tc.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$no',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tc.primary,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tc.tx1,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (arab.isNotEmpty) ...[
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                arab,
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: arSize * 0.85,
                  fontWeight: FontWeight.w600,
                  color: tc.arabicColor,
                  height: 2.2,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (latin.isNotEmpty) ...[
            Container(
              alignment: Alignment.centerLeft,
              child: Text(
                latin,
                style: TextStyle(
                  fontSize: latSize * 0.9,
                  color: tc.arabicColor,
                  fontStyle: FontStyle.italic,
                  height: 1.8,
                  fontFamily: 'Poppins',
                ),
                textAlign: TextAlign.start,
              ),
            ),
            const SizedBox(height: 4),
          ],
          if (tr.isNotEmpty) ...[
            Container(
              alignment: Alignment.centerLeft,
              child: Text(
                tr,
                style: TextStyle(
                  fontSize: trSize * 0.9,
                  color: tc.tx2,
                  height: 1.8,
                  fontFamily: 'Poppins',
                ),
                textAlign: TextAlign.start,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArtiCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final ThemeColors tc;
  final double arSize, trSize, latSize;
  final String lang;

  const _ArtiCard({
    super.key,
    required this.item,
    required this.tc,
    required this.arSize,
    required this.trSize,
    required this.latSize,
    required this.lang,
  });

  @override
  State<_ArtiCard> createState() => _ArtiCardState();
}

class _ArtiCardState extends State<_ArtiCard>
    with AutomaticKeepAliveClientMixin {
  List<AyahData>? _data;
  bool _loading = true;
  String? _loadedLang;

  @override
  bool get wantKeepAlive => true;

  bool get _shouldShowSeparateBismillah {
    final surah = widget.item['surah'] as int;
    final from = widget.item['from'] as int;
    return surah != 1 && surah != 9 && from == 1;
  }

  @override
  void initState() {
    super.initState();
    if (!_tryLoadSync()) {
      _loadAsync();
    }
  }

  @override
  void didUpdateWidget(_ArtiCard old) {
    super.didUpdateWidget(old);
    if (old.lang != widget.lang) {
      if (!_tryLoadSync()) {
        _loadAsync();
      } else {
        setState(() {});
      }
    }
  }

  bool _tryLoadSync() {
    final item = widget.item;
    final surah = item['surah'] as int;
    final from = item['from'] as int;
    final to = item['to'] as int;

    final List<AyahData> result = [];
    for (int a = from; a <= to; a++) {
      final d = QuranCacheService.instance.getCachedAyah(surah, a, widget.lang);
      if (d == null) return false;
      result.add(d);
    }
    _data = result;
    _loadedLang = widget.lang;
    _loading = false;
    return true;
  }

  Future<void> _loadAsync() async {
    if (_loadedLang == widget.lang && _data != null) return;
    if (mounted) setState(() => _loading = true);

    final item = widget.item;
    final surah = item['surah'] as int;
    final from = item['from'] as int;
    final to = item['to'] as int;

    final List<AyahData> result = [];
    for (int a = from; a <= to; a++) {
      final d = await QuranCacheService.instance
          .fetchAyah(surah, a, widget.lang);
      if (d != null) result.add(d);
    }
    if (mounted) {
      setState(() {
        _data = result;
        _loadedLang = widget.lang;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final item = widget.item;
    final tc = widget.tc;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: tc.bd, width: 0.5))),
            child: Row(
              children: [
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                      color: tc.gl, borderRadius: BorderRadius.circular(9)),
                  child: Center(
                    child: Text('${item['no']}',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: tc.primary,
                            fontFamily: 'Poppins')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['name'] ?? '',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: tc.tx1)),
                      Text(item['ref'] ?? '',
                          style: TextStyle(fontSize: 11, color: tc.tx2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: tc.primary),
                      ),
                    ),
                  )
                : _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final tc = widget.tc;
    if (_data == null || _data!.isEmpty) {
      return Text('Gagal memuat', style: TextStyle(fontSize: 11, color: tc.tx3));
    }

    final arabSize = widget.arSize;
    final translationSize = arabSize * 0.55;
    final latinSize = translationSize * 0.9;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Bismillah as separate section
        if (_shouldShowSeparateBismillah)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _buildSeparateBismillahBox(tc, arabSize),
          ),
        // Ayahs
        ..._data!.asMap().entries.map((entry) {
          final i = entry.key;
          final d = entry.value;
          final numAr = toArabicNumeral(d.ayah);
          final displayArab = _stripLeadingBismillahArab(d.arab, d.surah, d.ayah);

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i < _data!.length - 1
                  ? Border(bottom: BorderSide(color: tc.bd, width: 0.5))
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: displayArab,
                        style: TextStyle(
                          fontFamily: 'ScheherazadeNew',
                          fontSize: arabSize,
                          height: 2.5,
                          color: tc.tx1,
                        ),
                      ),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          width: 22, height: 22,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                              color: tc.primaryBg, shape: BoxShape.circle),
                          child: Center(
                            child: Text(numAr,
                                style: const TextStyle(
                                    fontFamily: 'ScheherazadeNew',
                                    fontSize: 10,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),

                if (d.latin.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '($numAr) ',
                          style: TextStyle(
                              fontSize: latinSize * 0.85,
                              color: tc.mint,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: d.latin,
                          style: TextStyle(
                              fontSize: latinSize,
                              color: tc.arabicColor,
                              fontStyle: FontStyle.italic,
                              height: 1.9),
                        ),
                      ]),
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],

                if (d.tr.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '($numAr) ',
                          style: TextStyle(
                              fontSize: translationSize * 0.85,
                              color: tc.primary,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600),
                        ),
                        TextSpan(
                          text: d.tr,
                          style: TextStyle(
                              fontSize: translationSize,
                              color: tc.tx2,
                              height: 1.8),
                        ),
                      ]),
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ─── TENTANG RUQYAH (ABOUT) - MULTI BAHASA ─────────────────────────────────

class _TentangRuqyah extends StatefulWidget {
  final ThemeColors tc;
  final String lang;

  const _TentangRuqyah({
    required this.tc,
    required this.lang,
  });

  @override
  State<_TentangRuqyah> createState() => _TentangRuqyahState();
}

class _TentangRuqyahState extends State<_TentangRuqyah> {
  Map<String, dynamic> _content = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadContent();
  }

  @override
  void didUpdateWidget(_TentangRuqyah old) {
    super.didUpdateWidget(old);
    if (old.lang != widget.lang) {
      _loadContent();
    }
  }

  Future<void> _loadContent() async {
    setState(() => _loading = true);

    final Map<String, Map<String, dynamic>> contents = {
      'id.indonesian': {
        'title': 'Ruqyah Syar\'iyyah',
        'subtitle': 'Pengobatan dengan Al-Qur\'an',
        'definition': 'Ruqyah Syar\'iyyah adalah pengobatan dengan menggunakan ayat-ayat Al-Qur\'an dan do\'a-do\'a yang diajarkan oleh Rasulullah ﷺ untuk mengobati berbagai penyakit fisik maupun non-fisik.',
        'purpose': 'Menjadi wasilah (perantara) kesembuhan dari Allah SWT, mengobati gangguan jin, sihir, ain (mata jahat), dan penyakit lainnya dengan izin Allah.',
        'conditions': '1. Niat ikhlas karena Allah\n2. Menggunakan bacaan dari Al-Qur\'an dan do\'a yang syar\'i\n3. Mengimani bahwa kesembuhan semata dari Allah\n4. Tidak mengandung kesyirikan',
        'procedure': '• Berwudhu terlebih dahulu\n• Membaca do\'a perlindungan\n• Membaca ayat-ayat ruqyah dengan tartil\n• Meniupkan pada telapak tangan dan mengusap tubuh\n• Berdo\'a memohon kesembuhan kepada Allah',
        'verses': '• Al-Fatihah (1-7)\n• Al-Baqarah 1-5\n• Al-Baqarah 102\n• Al-Baqarah 137\n• Ayat Kursi (Al-Baqarah 255)\n• Al-Baqarah 284-286\n• Dan ayat-ayat lainnya',
        'references': '• Hadits Riwayat Muslim, Bukhari, dan lainnya\n• Kitab Fathul Bari\n• Kitab Zad al-Ma\'ad\n• Fatwa Para Ulama',
        'refTitle': 'Referensi',
        'defTitle': 'Pengertian',
        'purpTitle': 'Tujuan',
        'condTitle': 'Syarat Ruqyah',
        'procTitle': 'Tata Cara',
        'versTitle': 'Ayat-Ayat Ruqyah',
      },
      'en.sahih': {
        'title': 'Ruqyah Syar\'iyyah',
        'subtitle': 'Healing with the Qur\'an',
        'definition': 'Ruqyah Syar\'iyyah is a treatment using verses of the Qur\'an and supplications taught by the Prophet Muhammad ﷺ to cure various physical and non-physical illnesses.',
        'purpose': 'To be a means (wasilah) of healing from Allah SWT, to treat disturbances from jinn, magic, evil eye (ain), and other illnesses with Allah\'s permission.',
        'conditions': '1. Sincere intention for Allah\'s sake\n2. Using recitations from the Qur\'an and authentic supplications\n3. Believing that healing comes solely from Allah\n4. Free from shirk (polytheism)',
        'procedure': '• Perform ablution (wudu) first\n• Recite protective supplications\n• Recite the ruqyah verses with proper tajweed\n• Blow into the palms and wipe over the body\n• Supplicate to Allah for healing',
        'verses': '• Al-Fatihah (1-7)\n• Al-Baqarah 1-5\n• Al-Baqarah 102\n• Al-Baqarah 137\n• Ayat al-Kursi (Al-Baqarah 255)\n• Al-Baqarah 284-286\n• And other verses',
        'references': '• Hadith narrated by Muslim, Bukhari, and others\n• Kitab Fathul Bari\n• Kitab Zad al-Ma\'ad\n• Fatwas of the Scholars',
        'refTitle': 'References',
        'defTitle': 'Definition',
        'purpTitle': 'Purpose',
        'condTitle': 'Conditions of Ruqyah',
        'procTitle': 'Procedure',
        'versTitle': 'Ruqyah Verses',
      },
      'ms.basmeih': {
        'title': 'Ruqyah Syar\'iyyah',
        'subtitle': 'Pengubatan dengan Al-Quran',
        'definition': 'Ruqyah Syar\'iyyah adalah pengubatan dengan menggunakan ayat-ayat Al-Quran dan doa-doa yang diajarkan oleh Rasulullah ﷺ untuk mengubati pelbagai penyakit fizikal mahupun bukan fizikal.',
        'purpose': 'Menjadi wasilah (perantara) kesembuhan dari Allah SWT, mengubati gangguan jin, sihir, ain (mata jahat), dan penyakit lain dengan izin Allah.',
        'conditions': '1. Niat ikhlas kerana Allah\n2. Menggunakan bacaan dari Al-Quran dan doa yang syar\'i\n3. Mengimani bahawa kesembuhan semata-mata dari Allah\n4. Tidak mengandungi kesyirikan',
        'procedure': '• Berwudhu terlebih dahulu\n• Membaca doa perlindungan\n• Membaca ayat-ayat ruqyah dengan tartil\n• Meniup pada telapak tangan dan mengusap tubuh\n• Berdoa memohon kesembuhan kepada Allah',
        'verses': '• Al-Fatihah (1-7)\n• Al-Baqarah 1-5\n• Al-Baqarah 102\n• Al-Baqarah 137\n• Ayat Kursi (Al-Baqarah 255)\n• Al-Baqarah 284-286\n• Dan ayat-ayat lainnya',
        'references': '• Hadis Riwayat Muslim, Bukhari, dan lainnya\n• Kitab Fathul Bari\n• Kitab Zad al-Ma\'ad\n• Fatwa Para Ulama',
        'refTitle': 'Rujukan',
        'defTitle': 'Pengertian',
        'purpTitle': 'Tujuan',
        'condTitle': 'Syarat Ruqyah',
        'procTitle': 'Tata Cara',
        'versTitle': 'Ayat-Ayat Ruqyah',
      },
    };

    String contentKey = widget.lang;
    if (!contents.containsKey(contentKey)) {
      final langCode = widget.lang.split('.')[0];
      final matchedKey = contents.keys.firstWhere(
        (key) => key.startsWith('$langCode.'),
        orElse: () => 'id.indonesian',
      );
      contentKey = matchedKey;
    }

    final content = contents[contentKey] ?? contents['id.indonesian']!;

    if (mounted) {
      setState(() {
        _content = content;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = widget.tc;

    if (_loading) {
      return Container(
        color: tc.bg3,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Container(
      color: tc.bg3,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: tc.bg1,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tc.bd),
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: tc.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.healing,
                    color: tc.primary,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _content['title'] ?? 'Ruqyah Syar\'iyyah',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: tc.tx1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _content['subtitle'] ?? 'Pengobatan dengan Al-Qur\'an',
                  style: TextStyle(
                    fontSize: 14,
                    color: tc.tx2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _InfoCard(
            tc: tc,
            icon: Icons.info_outline,
            title: _content['defTitle'] ?? 'Pengertian',
            content: _content['definition'] ?? '',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            tc: tc,
            icon: Icons.flag_outlined,
            title: _content['purpTitle'] ?? 'Tujuan',
            content: _content['purpose'] ?? '',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            tc: tc,
            icon: Icons.check_circle_outline,
            title: _content['condTitle'] ?? 'Syarat Ruqyah',
            content: _content['conditions'] ?? '',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            tc: tc,
            icon: Icons.format_list_bulleted,
            title: _content['procTitle'] ?? 'Tata Cara',
            content: _content['procedure'] ?? '',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            tc: tc,
            icon: Icons.book_outlined,
            title: _content['versTitle'] ?? 'Ayat-Ayat Ruqyah',
            content: _content['verses'] ?? '',
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tc.bg1,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tc.bd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: tc.primary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      _content['refTitle'] ?? 'Referensi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: tc.tx1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _content['references'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: tc.tx2,
                    height: 1.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

// ─── INFO CARD ──────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final ThemeColors tc;
  final IconData icon;
  final String title;
  final String content;

  const _InfoCard({
    required this.tc,
    required this.icon,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: tc.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tc.tx1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              color: tc.tx2,
              height: 1.8,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── LANG SHEET ──────────────────────────────────────────────────────────────

class _LangSheet extends StatefulWidget {
  final ThemeColors tc;
  final String currentLang;
  final void Function(String) onSelect;

  const _LangSheet({
    required this.tc,
    required this.currentLang,
    required this.onSelect,
  });

  @override
  State<_LangSheet> createState() => _LangSheetState();
}

class _LangSheetState extends State<_LangSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final tc = widget.tc;
    final filtered = _q.isEmpty
        ? kLangs
        : kLangs
            .where((l) =>
                l['name']!.toLowerCase().contains(_q.toLowerCase()) ||
                l['code']!.contains(_q.toLowerCase()))
            .toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          decoration:
              BoxDecoration(border: Border(bottom: BorderSide(color: tc.bd))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Translation Language',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tc.tx1)),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Search language...',
                  hintStyle: TextStyle(color: tc.tx3, fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: tc.tx3, size: 18),
                  filled: true,
                  fillColor: tc.bg2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, __) =>
                Divider(height: 0.5, color: tc.bd),
            itemBuilder: (_, i) {
              final l = filtered[i];
              final sel = l['id'] == widget.currentLang;
              return ListTile(
                dense: true,
                onTap: () => widget.onSelect(l['id']!),
                title: Text(l['name']!,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: tc.tx1)),
                subtitle: Text(l['code']!.toUpperCase(),
                    style: TextStyle(
                        fontSize: 10,
                        color: tc.tx3,
                        fontFamily: 'Poppins')),
                tileColor: sel ? tc.gl : null,
                trailing: sel
                    ? Icon(Icons.check_circle,
                        color: tc.primary, size: 18)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double topInset;

  _SliverTabBarDelegate({required this.child, this.topInset = 0});

  @override
  double get minExtent => 56.0 + topInset;

  @override
  double get maxExtent => 56.0 + topInset;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Material(
      color: Colors.transparent,
      child: child,
      elevation: overlapsContent ? 4.0 : 0.0,
    );
  }

  @override
  bool shouldRebuild(covariant _SliverTabBarDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.topInset != topInset;
  }
}