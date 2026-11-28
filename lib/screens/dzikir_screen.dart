// lib/screens/dzikir_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';
import '../data/app_data.dart';
import '../services/quran_cache_service.dart';
import '../services/preferences_service.dart';
import '../widgets/common_topbar.dart';
import '../features/qibla_prayer/qibla_prayer_screen.dart';
 
class DzikirScreen extends StatefulWidget {
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;
 
  const DzikirScreen({
    super.key,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
  });
 
  @override
  State<DzikirScreen> createState() => _DzikirScreenState();
}
 
class _DzikirScreenState extends State<DzikirScreen> {
  String _type = 'pagi';
  String _lang = 'id.indonesian';
  late PageController _pageController;
 
  final Map<String, Map<int, ValueNotifier<int>>> _counters = {
    'pagi': {},
    'petang': {},
    'bafta': {},
  };
 
  final Map<String, ScrollController> _scrollControllers = {
    'pagi': ScrollController(),
    'petang': ScrollController(),
    'bafta': ScrollController(),
  };
  bool _showTopBar = true;
  double _lastOffset = 0;
 
  // Daftar ayat dengan info apakah perlu bismillah atau tidak
  final List<Map<String, dynamic>> _ayatDzikirWajib = [
    {"no": 5, "name": "Ayat Kursi", "surah": 2, "from": 255, "to": 255, "ref": "Al-Baqarah 255", "needBismillah": false},
    {"no": 22, "name": "Al-Ikhlas", "surah": 112, "from": 1, "to": 4, "ref": "Al-Ikhlas 1–4", "needBismillah": true},
    {"no": 23, "name": "Al-Falaq", "surah": 113, "from": 1, "to": 5, "ref": "Al-Falaq 1–5", "needBismillah": true},
    {"no": 24, "name": "An-Nas", "surah": 114, "from": 1, "to": 6, "ref": "An-Nas 1–6", "needBismillah": true},
  ];
 
  final List<Map<String, dynamic>> _ayatKursiTigaQul = [
    {"name": "Ayat Kursi", "surah": 2, "from": 255, "to": 255, "ref": "Al-Baqarah 255", "needBismillah": false},
    {"name": "Al-Ikhlas", "surah": 112, "from": 1, "to": 4, "ref": "Al-Ikhlas 1–4", "needBismillah": true},
    {"name": "Al-Falaq", "surah": 113, "from": 1, "to": 5, "ref": "Al-Falaq 1–5", "needBismillah": true},
    {"name": "An-Nas", "surah": 114, "from": 1, "to": 6, "ref": "An-Nas 1–6", "needBismillah": true},
  ];
 
  static const String _staticAyatKursiMarker =
      'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ';
 
  @override
  void initState() {
    super.initState();
    _lang = PreferencesService.instance.lang;
    _loadCounters();
    for (final controller in _scrollControllers.values) {
      controller.addListener(_handleScroll);
    }
    int initialPage = 0;
    if (_type == 'petang') initialPage = 1;
    if (_type == 'bafta') initialPage = 2;
    _pageController = PageController(initialPage: initialPage);
    // Prefetch semua ayat yang dipakai di ke-3 tab sekali di awal, supaya
    // saat user scroll, card ayat sudah bisa langsung ambil dari cache
    // secara sinkron (tanpa fase loading yang bikin tinggi card melonjak
    // mendadak dan scroll jadi "lari kemana-mana").
    _prefetchAllAyat();
  }
 
  Future<void> _prefetchAllAyat() async {
    final lang = PreferencesService.instance.lang;
    final surahs = <int>{};
    for (final type in ['pagi', 'petang', 'bafta']) {
      for (final entry in _getDzikirList(type)) {
        if (entry['isAyat'] == true) {
          final s = int.tryParse(entry['surah']?.toString() ?? '');
          if (s != null) surahs.add(s);
        }
      }
    }
    for (final s in surahs) {
      await QuranCacheService.instance.fetchSurahTranslations(s, lang);
    }
    if (mounted) setState(() {});
  }
 
  @override
  void dispose() {
    for (final controller in _scrollControllers.values) {
      controller.removeListener(_handleScroll);
      controller.dispose();
    }
    _pageController.dispose();
    for (final typeMap in _counters.values) {
      for (final n in typeMap.values) {
        n.dispose();
      }
    }
    super.dispose();
  }
 
  void _handleScroll() {
    final activeController = _scrollControllers[_type];
    if (activeController == null || !activeController.hasClients) return;
    if (activeController.position.outOfRange) return;
    final offset = activeController.offset;
    final delta = offset - _lastOffset;
 
    if (offset <= 20) {
      if (!_showTopBar) setState(() => _showTopBar = true);
      _lastOffset = offset;
      return;
    }
 
    if (delta.abs() < 6) return;
 
    final scrollingDown = delta > 0;
    if (scrollingDown && _showTopBar) {
      setState(() => _showTopBar = false);
    } else if (!scrollingDown && !_showTopBar) {
      setState(() => _showTopBar = true);
    }
    _lastOffset = offset;
  }
 
  Future<void> _loadCounters() async {
    final prefs = PreferencesService.instance;
    for (final t in ['pagi', 'petang', 'bafta']) {
      final saved = prefs.getDzikirCounters(t);
      saved.forEach((k, v) {
        final idx = int.tryParse(k) ?? 0;
        _counters[t]![idx] = ValueNotifier<int>(v);
      });
    }
    if (mounted) setState(() {});
  }
 
  Future<void> _saveCounters(String type) async {
    final map = <String, int>{};
    _counters[type]!.forEach((k, v) => map[k.toString()] = v.value);
    await PreferencesService.instance.saveDzikirCounters(type, map);
  }
 
  ValueNotifier<int> _counterFor(int idx, String type) {
    return _counters[type]!.putIfAbsent(idx, () => ValueNotifier<int>(0));
  }
 
  void _tap(int idx, String type) {
    HapticFeedback.lightImpact();
 
    final dzList = _getDzikirList(type);
    final dz = dzList[idx];
    final countStr = dz['count'] ?? '';
 
    int target = 33;
    final match = RegExp(r'\d+').firstMatch(countStr);
    if (match != null) {
      target = int.tryParse(match.group(0) ?? '') ?? 33;
    }
 
    final notifier = _counterFor(idx, type);
    final current = notifier.value + 1;
    notifier.value = current;
 
    if (current == target) {
      Future.delayed(Duration.zero, () => HapticFeedback.heavyImpact());
      Future.delayed(const Duration(milliseconds: 250), () => HapticFeedback.heavyImpact());
      Future.delayed(const Duration(milliseconds: 500), () => HapticFeedback.heavyImpact());
    }
 
    _saveCounters(type);
  }
 
  void _reset(int idx, String type) {
    HapticFeedback.mediumImpact();
    _counterFor(idx, type).value = 0;
    _saveCounters(type);
  }
 
  ThemeColors get tc => ThemeColors(widget.themeStr);
  double get arSize =>
      const {'S': 24.0, 'M': 28.0, 'L': 32.0, 'XL': 38.0, 'XXL': 44.0, 'XXXL': 52.0}[widget.fontSize] ??
      28.0;
  double get trSize =>
      const {'S': 13.0, 'M': 16.0, 'L': 19.0, 'XL': 22.0, 'XXL': 26.0, 'XXXL': 30.0}[widget.fontSize] ??
      16.0;
 
  Map<String, dynamic> _buildPembukaItem() => {
        'ar': 'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ\nبِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        'latin': '',
        'tr': 'Aku berlindung kepada Allah dari setan yang terkutuk\nDengan menyebut nama Allah Yang Maha Pengasih lagi Maha Penyayang',
        'count': '×1',
        'isAyat': false,
        'showBismillah': false,
        'isPembuka': true,
        'needBismillah': false,
        'name': 'Pembuka',
      };

  List<Map<String, dynamic>> _getDzikirList(String type) {
    if (type == 'pagi' || type == 'petang') {
      final List<Map<String, dynamic>> result = [];
      // ─── TA'AWUDZ & BISMILLAH DIGABUNG DALAM SATU CARD ──────────
      result.add(_buildPembukaItem());
 
      // Ayat-ayat wajib
      for (final ayat in _ayatDzikirWajib) {
        final surah = ayat['surah'] as int;
        final needBismillah = ayat['needBismillah'] as bool;
 
        result.add({
          'ar': ayat['name'] ?? '',
          'latin': '',
          'tr': ayat['ref'] ?? '',
          'count': '×1',
          'isAyat': true,
          'surah': surah.toString(),
          'from': ayat['from'].toString(),
          'to': ayat['to'].toString(),
          'showBismillah': (needBismillah && surah != 1),
          'isPembuka': false,
          'needBismillah': needBismillah,
          'name': ayat['name'] ?? '',
        });
      }
 
      // Doa-doa dari kDzikir (sudah ada name di dalamnya)
      final doaList = kDzikir[type] ?? [];
      for (final doa in doaList) {
        final hasName = doa.containsKey('name') && doa['name']!.isNotEmpty;
        result.add({
          'ar': doa['ar'] ?? '',
          'latin': doa['latin'] ?? '',
          'tr': doa['tr'] ?? '',
          'count': doa['count'] ?? '×1',
          'isAyat': false,
          'showBismillah': false,
          'isPembuka': false,
          'needBismillah': false,
          'isHadits': hasName,
          'name': hasName ? doa['name']! : '',
        });
      }
 
      return result;
    } else {
      final List<Map<String, dynamic>> result = [];
      // ─── TA'AWUDZ & BISMILLAH DIGABUNG DALAM SATU CARD (HEMAT RUANG) ───
      result.add(_buildPembukaItem());
      final baftaList = kDzikir['bafta'] ?? [];
 
      for (final item in baftaList) {
        final arabText = item['ar'] ?? '';
        final isOldStaticAyatKursi = arabText.startsWith(_staticAyatKursiMarker);
 
        if (isOldStaticAyatKursi) {
          for (final ayat in _ayatKursiTigaQul) {
            final surah = ayat['surah'] as int;
            final needBismillah = ayat['needBismillah'] as bool;
 
            result.add({
              'ar': ayat['name'] ?? '',
              'latin': '',
              'tr': ayat['ref'] ?? '',
              'count': '×1',
              'isAyat': true,
              'surah': surah.toString(),
              'from': ayat['from'].toString(),
              'to': ayat['to'].toString(),
              'showBismillah': (needBismillah && surah != 1),
              'isPembuka': false,
              'needBismillah': needBismillah,
              'name': ayat['name'] ?? '',
            });
          }
          continue;
        }
 
        final hasName = item.containsKey('name') && item['name']!.isNotEmpty;
        result.add({
          'ar': item['ar'] ?? '',
          'latin': item['latin'] ?? '',
          'tr': item['tr'] ?? '',
          'count': item['count'] ?? '×1',
          'isAyat': false,
          'showBismillah': false,
          'isPembuka': false,
          'needBismillah': false,
          'isHadits': hasName,
          'name': hasName ? item['name']! : '',
        });
      }
 
      return result;
    }
  }
 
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
 
  void _switchType(String type) {
    if (type == _type) return;
    setState(() => _type = type);
    int targetPage = 0;
    if (type == 'petang') targetPage = 1;
    if (type == 'bafta') targetPage = 2;
    _pageController.animateToPage(
      targetPage,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }
 
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final topInset = mq.viewPadding.top;
 
    // Status bar (baterai/sinyal/jam) SELALU harus tertutup warna hijau +
    // ikon terang, terlepas dari CommonTopBar sedang show/hide.
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));
 
    return Column(
      children: [
        // ─── Penjaga permanen area status bar ──────────────────────────
        // Tinggi = topInset, TIDAK ikut animasi collapse. Ditaruh di alur
        // layout normal (bukan overlay Stack) supaya dia benar-benar
        // mendorong konten di bawahnya (tab bar & list), bukan menimpanya.
        // Ini yang sebelumnya jadi penyebab tab bar "hilang": overlay hijau
        // di atas Stack tetap diam di y=0..topInset, sementara Column di
        // bawahnya ikut naik saat topbar collapse ke tinggi 0, sehingga
        // tab bar ikut naik ke y=0 dan jadi ketutup overlay hijau itu.
        Container(
          color: AppColors.g,
          height: topInset,
          width: double.infinity,
        ),
 
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _showTopBar
              ? MediaQuery(
                  // CommonTopBar secara internal juga menambahkan topInset
                  // ke padding atasnya sendiri (dirancang untuk dipakai
                  // sebagai elemen paling atas layar). Karena topInset di
                  // sini sudah "dijatahkan" lewat spacer permanen di atas,
                  // beri tahu CommonTopBar bahwa inset atas = 0 supaya
                  // tidak dobel spasi hijau saat topbar sedang full-show.
                  data: mq.copyWith(
                    padding: mq.padding.copyWith(top: 0),
                    viewPadding: mq.viewPadding.copyWith(top: 0),
                    viewInsets: mq.viewInsets.copyWith(top: 0),
                  ),
                  child: CommonTopBar(
                    title: 'Dzikir',
                    subtitle: _getSubtitle(),
                    themeStr: widget.themeStr,
                    fontSize: widget.fontSize,
                    onThemeChange: widget.onThemeChange,
                    onFontChange: widget.onFontChange,
                    extra: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.explore_outlined,
                              color: Colors.white, size: 24),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QiblaPrayerScreen(
                                  themeStr: widget.themeStr,
                                ),
                              ),
                            );
                          },
                          tooltip: 'Arah Kiblat & Jadwal Salat',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: const Icon(Icons.translate,
                              color: Colors.white, size: 20),
                          onPressed: _showLangSheet,
                          tooltip: 'Language',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity, height: 0),
        ),
 
        Container(
          decoration: BoxDecoration(
            color: tc.bg1,
            border: Border(bottom: BorderSide(color: tc.bd, width: 0.5)),
          ),
          child: Row(
            children: [
              _tabBtn('☀️ Morning', 'pagi'),
              _tabBtn('🌙 Evening', 'petang'),
              _tabBtn('📿 After Prayer', 'bafta'),
            ],
          ),
        ),
 
        Expanded(
          child: Container(
            color: tc.bg3,
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                String newType = 'pagi';
                if (index == 1) newType = 'petang';
                if (index == 2) newType = 'bafta';
                if (newType != _type) {
                  setState(() {
                    _type = newType;
                  });
                }
              },
              children: [
                _buildDzikirListWidget('pagi'),
                _buildDzikirListWidget('petang'),
                _buildDzikirListWidget('bafta'),
              ],
            ),
          ),
        ),
      ],
    );
  }
 
  Widget _buildDzikirListWidget(String type) {
    final dzList = _getDzikirList(type);
    final activeController = _scrollControllers[type];
    final bottomSpace = (MediaQuery.of(context).size.height * 0.42).clamp(220.0, 380.0);
    return ListView.builder(
      key: ValueKey(type),
      controller: activeController,
      padding: EdgeInsets.fromLTRB(10, 10, 10, bottomSpace),
      physics: const BouncingScrollPhysics(),
      itemCount: dzList.length,
      itemBuilder: (_, i) {
        final dz = dzList[i];
        final isPembuka = dz['isPembuka'] == true;
 
        if (isPembuka) {
          return _PembukaCard(
            key: ValueKey('${type}_$i'),
            tc: tc,
            dz: dz,
            arSize: arSize,
            trSize: trSize,
          );
        }
 
        return _DzikirCard(
          key: ValueKey('${type}_$i'),
          tc: tc,
          dz: dz,
          countNotifier: _counterFor(i, type),
          arSize: arSize,
          trSize: trSize,
          onTap: () => _tap(i, type),
          onReset: () => _reset(i, type),
          isAyat: dz['isAyat'] == true,
          surah: dz['surah'] ?? '',
          from: dz['from'] ?? '',
          to: dz['to'] ?? '',
          showBismillah: dz['showBismillah'] == true,
          isHadits: dz['isHadits'] == true,
          name: dz['name'] ?? '',
        );
      },
    );
  }
 
  String _getSubtitle() {
    switch (_type) {
      case 'pagi':
        return 'Morning Dhikr';
      case 'petang':
        return 'Evening Dhikr';
      case 'bafta':
        return 'After Prayer Dhikr';
      default:
        return 'Morning & Evening Dhikr';
    }
  }
 
  Widget _tabBtn(String label, String type) {
    final on = type == _type;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchType(type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: on ? tc.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: on ? tc.primary : tc.tx3,
            ),
          ),
        ),
      ),
    );
  }
}
 
// ─── PEMBUKA CARD (TA'AWUDZ & BISMILLAH) ──────────────────────────────────
 
class _PembukaCard extends StatelessWidget {
  final ThemeColors tc;
  final Map<String, dynamic> dz;
  final double arSize;
  final double trSize;
 
  const _PembukaCard({
    super.key,
    required this.tc,
    required this.dz,
    required this.arSize,
    required this.trSize,
  });
 
  // Panel terjemahan geser dari kanan — HANYA menampilkan teks terjemahan
  // (dibungkus tanda kutip), tanpa ayat/teks Arab. User klik card, panel
  // langsung tampil dengan terjemahannya saja.
  void _showTranslationDrawer(BuildContext context, List<String> arabTexts, List<String> translationTexts) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withOpacity(0.4),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: 0.85,
            heightFactor: 1.0,
            child: Material(
              color: tc.bg1,
              child: GestureDetector(
                onHorizontalDragUpdate: (details) {
                  if (details.primaryDelta! > 10) {
                    Navigator.pop(context);
                  }
                },
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Pembuka',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: tc.tx1,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        Divider(color: tc.bd),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ListView(
                            physics: const BouncingScrollPhysics(),
                            children: [
                              Text(
                                '"${translationTexts[0]}"',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: tc.tx2,
                                  fontFamily: 'Poppins',
                                  height: 1.6,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Divider(color: tc.bd),
                              const SizedBox(height: 16),
                              Text(
                                '"${translationTexts[1]}"',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: tc.tx2,
                                  fontFamily: 'Poppins',
                                  height: 1.6,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(anim1),
          child: child,
        );
      },
    );
  }
 
  @override
  Widget build(BuildContext context) {
    final arabTexts = dz['ar']!.split('\n');
    final translationTexts = dz['tr']!.split('\n');
 
    return GestureDetector(
      onTap: () => _showTranslationDrawer(context, arabTexts, translationTexts),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tc.bg1,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: tc.primary.withOpacity(0.15),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: tc.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Pembuka',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: tc.primary,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              alignment: Alignment.centerRight,
              child: Text(
                arabTexts[0],
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: arSize,
                  height: 2.0,
                  color: tc.tx1,
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 1,
              color: tc.bd.withOpacity(0.3),
              margin: const EdgeInsets.symmetric(vertical: 4),
            ),
            const SizedBox(height: 12),
            Container(
              alignment: Alignment.centerRight,
              child: Text(
                arabTexts[1],
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: arSize,
                  height: 2.0,
                  color: tc.tx1,
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
 
// ─── DZIKIR CARD ───────────────────────────────────────────────────────────
 
class _DzikirCard extends StatefulWidget {
  final ThemeColors tc;
  final Map<String, dynamic> dz;
  final ValueNotifier<int> countNotifier;
  final double arSize, trSize;
  final VoidCallback onTap;
  final VoidCallback onReset;
  final bool isAyat;
  final String surah;
  final String from;
  final String to;
  final bool showBismillah;
  final bool isHadits;
  final String name;
 
  const _DzikirCard({
    super.key,
    required this.tc,
    required this.dz,
    required this.countNotifier,
    required this.arSize,
    required this.trSize,
    required this.onTap,
    required this.onReset,
    this.isAyat = false,
    this.surah = '',
    this.from = '',
    this.to = '',
    this.showBismillah = false,
    this.isHadits = false,
    this.name = '',
  });
 
  @override
  State<_DzikirCard> createState() => _DzikirCardState();
}
 
class _DzikirCardState extends State<_DzikirCard> {
  String _arabText = '';
  String _bismillahText = '';
  String _translationText = '';
  bool _loading = true;
 
  static const String _bismillahStatic =
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';
 
  static const List<String> _bismillahVariants = [
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
    'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
    'بسم الله الرحمن الرحيم',
  ];
 
  static const List<String> _arabicIndicDigits = [
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];
 
  static final RegExp _diacritics =
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');
 
  String _normalizeArabic(String s) => s
      .replaceAll(_diacritics, '')
      .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
      .replaceAll(RegExp(r'\s+'), '');
 
  String _stripLeadingBismillah(String rawText) {
    final text = rawText.trim();
    for (final variant in _bismillahVariants) {
      final targetNorm = _normalizeArabic(variant);
      if (targetNorm.isEmpty) continue;
      var normSoFar = '';
      for (int i = 0; i < text.length; i++) {
        normSoFar += _normalizeArabic(text[i]);
        if (normSoFar.length >= targetNorm.length) {
          if (normSoFar == targetNorm) {
            return text.substring(i + 1).trim();
          }
          break;
        }
      }
    }
    return text;
  }
 
  String _ayahMarker(int number) {
    final digits =
        number.toString().split('').map((d) => _arabicIndicDigits[int.parse(d)]).join();
    return ' ﴿$digits﴾';
  }
 
  @override
  void initState() {
    super.initState();
    if (widget.isAyat) {
      // Coba ambil dari cache SECARA SINKRON dulu (data ini sudah
      // di-prefetch oleh _DzikirScreenState.initState). Kalau berhasil,
      // card langsung render penuh di frame pertama — tidak pernah lewat
      // fase loading, jadi tingginya tidak melonjak mendadak saat di-
      // scroll (itu penyebab scroll "lari kemana-mana" sebelumnya).
      // Kalau belum ke-cache (mis. prefetch belum selesai), fallback ke
      // fetch async seperti biasa.
      _tryLoadFromCacheSync();
      if (_loading) {
        _loadAyat();
      }
    } else {
      _arabText = widget.dz['ar'] ?? '';
      _translationText = widget.dz['tr'] ?? '';
      _loading = false;
    }
  }
 
  // Versi sinkron dari _loadAyat: hanya baca dari QuranCacheService.memCache
  // (tanpa network call). Kalau salah satu ayat dalam rentang belum ada di
  // cache, langsung berhenti dan biarkan _loading tetap true (supaya
  // _loadAyat() async yang menyelesaikannya seperti biasa).
  void _tryLoadFromCacheSync() {
    final surah = int.tryParse(widget.surah) ?? 0;
    final from = int.tryParse(widget.from) ?? 0;
    final to = int.tryParse(widget.to) ?? 0;
    final lang = PreferencesService.instance.lang;
 
    final arabBuffer = StringBuffer();
    final trBuffer = StringBuffer();
    final bismillah = (widget.showBismillah && surah != 1) ? _bismillahStatic : '';
 
    for (int a = from; a <= to; a++) {
      final key = '${surah}_${a}_$lang';
      final cached = QuranCacheService.instance.memCache[key];
      if (cached == null) return; // belum lengkap ke-cache, batalkan
      final data = AyahData.fromMap(cached as Map<String, dynamic>);
      final cleanedArab = _stripLeadingBismillah(data.arab);
 
      arabBuffer.write(cleanedArab);
      arabBuffer.write(_ayahMarker(a));
      if (a < to) arabBuffer.write(' ');
 
      trBuffer.write(data.tr);
      trBuffer.write(' ($a)');
      if (a < to) trBuffer.write(' ');
    }
 
    _arabText = arabBuffer.toString().trim();
    _bismillahText = bismillah;
    _translationText = trBuffer.toString().trim();
    _loading = false;
  }
 
  Future<void> _loadAyat() async {
    final surah = int.tryParse(widget.surah) ?? 0;
    final from = int.tryParse(widget.from) ?? 0;
    final to = int.tryParse(widget.to) ?? 0;
    final lang = PreferencesService.instance.lang;
 
    String bismillah = '';
    final arabBuffer = StringBuffer();
    final trBuffer = StringBuffer();
 
    if (widget.showBismillah && surah != 1) {
      bismillah = _bismillahStatic;
    }
 
    for (int a = from; a <= to; a++) {
      final data = await QuranCacheService.instance
          .fetchAyah(surah, a, lang);
      if (data == null || !mounted) continue;
 
      final cleanedArab = _stripLeadingBismillah(data.arab);
 
      arabBuffer.write(cleanedArab);
      arabBuffer.write(_ayahMarker(a));
      if (a < to) arabBuffer.write(' ');
 
      trBuffer.write(data.tr);
      trBuffer.write(' ($a)');
      if (a < to) trBuffer.write(' ');
    }
 
    if (mounted) {
      setState(() {
        _arabText = arabBuffer.toString().trim();
        _bismillahText = bismillah;
        _translationText = trBuffer.toString().trim();
        _loading = false;
      });
    }
  }
 
  @override
  Widget build(BuildContext context) {
    final tc = widget.tc;
    final isHadits = widget.isHadits;
    final name = widget.name;
 
    return GestureDetector(
      onTap: () => _showTranslationDrawer(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tc.bg1,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tc.bd),
        ),
        child: _loading
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tc.primary,
                    ),
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER: Name & Count
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Title / Name
                      if (widget.isAyat || isHadits || name.isNotEmpty)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.isAyat)
                                Text(
                                  '${_getSurahName}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: tc.primary,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              if (isHadits)
                                Text(
                                  '$name',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: tc.primary,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              if (widget.isAyat)
                                Text(
                                  widget.dz['tr'] ?? '',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: tc.tx3,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      // Count Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: tc.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.dz['count'] ?? '×1',
                          style: TextStyle(
                            fontSize: 10,
                            color: tc.primary,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
 
                  // BISMILLAH (if any)
                  if (_bismillahText.isNotEmpty) ...[
                    Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(bottom: 8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: tc.bd.withOpacity(0.4)),
                        ),
                      ),
                      child: Text(
                        _bismillahText,
                        style: TextStyle(
                          fontFamily: 'ScheherazadeNew',
                          fontSize: widget.arSize * 0.9,
                          height: 2.4,
                          color: tc.arabicColor,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  ],
 
                  // ARABIC TEXT
                  Container(
                    alignment: Alignment.centerRight,
                    child: Text(
                      _arabText,
                      style: TextStyle(
                        fontFamily: 'ScheherazadeNew',
                        fontSize: widget.arSize,
                        height: 2.4,
                        color: tc.tx1,
                        fontWeight: FontWeight.w400,
                      ),
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                    ),
                  ),
 
                  const SizedBox(height: 12),
                  const SizedBox(height: 10),
 
                  // COUNTER CONTROLS
                  Container(
                    padding: const EdgeInsets.only(top: 12),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: tc.bd.withOpacity(0.5))),
                    ),
                    child: ValueListenableBuilder<int>(
                      valueListenable: widget.countNotifier,
                      builder: (_, count, __) {
                        final countStr = widget.dz['count'] as String? ?? '';
                        final match = RegExp(r'\d+').firstMatch(countStr);
                        final target = match != null ? (int.tryParse(match.group(0) ?? '') ?? 1) : 1;
                        final isComplete = count >= target;

                        return Row(
                          children: [
                            // Tombol Reset di sisi kiri
                            GestureDetector(
                              onTap: widget.onReset,
                              child: Container(
                                width: 38,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: tc.gl,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: tc.primary.withOpacity(0.18)),
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                    color: tc.primary.withOpacity(0.75),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Tombol Hitung Lebar / Panjang di Tengah (Warna lembut & halus agar tidak mengganggu bacaan)
                            Expanded(
                              child: Material(
                                color: Colors.transparent,
                                child: Ink(
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: isComplete
                                        ? tc.primary.withOpacity(0.18)
                                        : tc.primary.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isComplete
                                          ? tc.primary.withOpacity(0.50)
                                          : tc.primary.withOpacity(0.25),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: widget.onTap,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          isComplete ? Icons.check_circle_rounded : Icons.add_rounded,
                                          size: 19,
                                          color: tc.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 150),
                                          transitionBuilder: (child, anim) =>
                                              ScaleTransition(scale: anim, child: child),
                                          child: Text(
                                            '$count',
                                            key: ValueKey(count),
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: tc.primary,
                                              fontFamily: 'Poppins',
                                            ),
                                          ),
                                        ),
                                        Text(
                                          ' / ${target}x',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: tc.primary.withOpacity(0.70),
                                            fontFamily: 'Poppins',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Penyeimbang Simetris di sisi kanan (Target Badge / Status Selesai)
                            Container(
                              width: 38,
                              height: 42,
                              decoration: BoxDecoration(
                                color: isComplete
                                    ? tc.primary.withOpacity(0.18)
                                    : tc.gl,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isComplete
                                      ? tc.primary.withOpacity(0.50)
                                      : tc.primary.withOpacity(0.18),
                                  width: 1.2,
                                ),
                              ),
                              child: Center(
                                child: isComplete
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: tc.primary,
                                      )
                                    : Text(
                                        '${target}x',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: tc.primary.withOpacity(0.85),
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
 
  // Panel terjemahan geser dari kanan — HANYA menampilkan terjemahan
  // (dibungkus tanda kutip), tanpa ayat/teks Arab dan tanpa bismillah Arab.
  // User klik card, panel langsung tampil dengan terjemahannya saja.
  void _showTranslationDrawer(BuildContext context) {
    final tc = widget.tc;
    final hasLatin = widget.dz.containsKey('latin') && (widget.dz['latin'] ?? '').isNotEmpty;
    final latinText = widget.dz['latin'] ?? '';
    final title = widget.isAyat
        ? _getSurahName
        : (widget.name.isNotEmpty ? widget.name : 'Terjemahan');
 
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withOpacity(0.4),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: 0.85,
            heightFactor: 1.0,
            child: Material(
              color: tc.bg1,
              child: GestureDetector(
                onHorizontalDragUpdate: (details) {
                  if (details.primaryDelta! > 10) {
                    Navigator.pop(context);
                  }
                },
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: tc.tx1,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        Divider(color: tc.bd),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ListView(
                            physics: const BouncingScrollPhysics(),
                            children: [
                              if (hasLatin) ...[
                                Text(
                                  latinText,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: tc.arabicColor,
                                    fontStyle: FontStyle.italic,
                                    fontFamily: 'Poppins',
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              Text(
                                '"$_translationText"',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: tc.tx2,
                                  fontFamily: 'Poppins',
                                  height: 1.6,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(anim1),
          child: child,
        );
      },
    );
  }
 
  String get _getSurahName {
    final surahNum = int.tryParse(widget.surah) ?? 0;
    final surahNames = {
      1: 'Al-Fatihah',
      2: 'Al-Baqarah',
      3: 'Ali Imran',
      4: 'An-Nisa',
      5: 'Al-Ma\'idah',
      6: 'Al-An\'am',
      7: 'Al-A\'raf',
      8: 'Al-Anfal',
      9: 'At-Taubah',
      10: 'Yunus',
      20: 'Taha',
      23: 'Al-Mu\'minun',
      36: 'Yasin',
      37: 'Ash-Shaffat',
      40: 'Ghafir',
      46: 'Al-Ahqaf',
      55: 'Ar-Rahman',
      59: 'Al-Hasyr',
      72: 'Al-Jinn',
      112: 'Al-Ikhlas',
      113: 'Al-Falaq',
      114: 'An-Nas',
    };
    return surahNames[surahNum] ?? 'Surah $surahNum';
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
              Text(
                'Translation Language',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tc.tx1,
                  fontFamily: 'Poppins',
                ),
              ),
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
                title: Text(
                  l['name']!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: tc.tx1,
                    fontFamily: 'Poppins',
                  ),
                ),
                subtitle: Text(
                  l['code']!.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    color: tc.tx3,
                    fontFamily: 'Poppins',
                  ),
                ),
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
 