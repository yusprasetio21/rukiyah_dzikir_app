// lib/services/quran_cache_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'preferences_service.dart';

/// Cache ayat Al-Quran ke file lokal.
/// Pertama kali fetch dari alquran.cloud, berikutnya baca dari cache.
class QuranCacheService {
  QuranCacheService._();
  static final instance = QuranCacheService._();

  final _memCache = <String, dynamic>{};
  Map<String, dynamic> get memCache => _memCache;
  String? _cacheDir;
  bool _isInitialized = false;

  Map<String, dynamic>? _quranAllData;
  bool _quranAllLoaded = false;

  Future<String> getQuranAllPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/quran_all.json';
  }

  Future<bool> isQuranAllDownloaded() async {
    final file = File(await getQuranAllPath());
    return await file.exists();
  }

  Future<void> downloadQuranAll({void Function(double progress)? onProgress}) async {
    final file = File(await getQuranAllPath());
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse('https://api.alquran.cloud/v1/quran/quran-uthmani'));
      final response = await client.send(request);
      final total = response.contentLength ?? 1800000;
      int downloaded = 0;
      final bytes = <int>[];

      await for (final chunk in response.stream) {
        bytes.addAll(chunk);
        downloaded += chunk.length;
        if (onProgress != null) {
          onProgress(downloaded / total);
        }
      }

      await file.writeAsBytes(bytes);
      final raw = utf8.decode(bytes);
      _quranAllData = json.decode(raw) as Map<String, dynamic>;
      _quranAllLoaded = true;
    } finally {
      client.close();
    }
  }

  Future<void> loadQuranAll() async {
    if (_quranAllLoaded && _quranAllData != null) return;
    final file = File(await getQuranAllPath());
    if (await file.exists()) {
      final content = await file.readAsString();
      _quranAllData = json.decode(content) as Map<String, dynamic>;
      _quranAllLoaded = true;
    }
  }

  List<Map<String, dynamic>> getSurahList() {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return [];
    final surahs = data['surahs'] as List;
    return surahs.map((s) {
      final m = s as Map<String, dynamic>;
      return {
        'number': m['number'],
        'name': m['name'],
        'englishName': m['englishName'],
        'englishNameTranslation': m['englishNameTranslation'],
        'numberOfAyahs': (m['ayahs'] as List).length,
      };
    }).toList();
  }

  String getSurahName(int surahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return 'Surah $surahNumber';
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return 'Surah $surahNumber';
    final surahs = data['surahs'] as List;
    final s = surahs.firstWhere(
      (element) => (element as Map)['number'] == surahNumber,
      orElse: () => null,
    );
    if (s == null) return 'Surah $surahNumber';
    return (s as Map)['englishName'] as String? ?? 'Surah $surahNumber';
  }

  String getSurahArabicName(int surahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return '';
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return '';
    final surahs = data['surahs'] as List;
    final s = surahs.firstWhere(
      (element) => (element as Map)['number'] == surahNumber,
      orElse: () => null,
    );
    if (s == null) return '';
    return (s as Map)['name'] as String? ?? '';
  }

  int getJuzForAyah(int surahNumber, int ayahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return 1;
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return 1;
    final surahs = data['surahs'] as List;
    final s = surahs.firstWhere(
      (element) => (element as Map)['number'] == surahNumber,
      orElse: () => null,
    );
    if (s == null) return 1;
    final ayahs = s['ayahs'] as List;
    final a = ayahs.firstWhere(
      (element) => (element as Map)['numberInSurah'] == ayahNumber,
      orElse: () => null,
    );
    if (a == null) return 1;
    return (a as Map)['juz'] as int? ?? 1;
  }

  List<Map<String, dynamic>> getSurahAyahs(int surahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return [];
    final surahs = data['surahs'] as List;
    final s = surahs.firstWhere(
      (element) => (element as Map)['number'] == surahNumber,
      orElse: () => null,
    );
    if (s == null) return [];
    final ayahs = s['ayahs'] as List;
    return ayahs.map((ay) {
      final a = ay as Map<String, dynamic>;
      return {
        'surah': surahNumber,
        'ayah': a['numberInSurah'] ?? 0,
        'text': a['text'] ?? '',
        'page': a['page'],
        'juz': a['juz'],
      };
    }).toList();
  }

  List<Map<String, dynamic>> getJuzAyahs(int juzNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return [];
    final surahs = data['surahs'] as List;
    final list = <Map<String, dynamic>>[];
    for (final s in surahs) {
      final sMap = s as Map<String, dynamic>;
      final surahNumber = sMap['number'] as int;
      final ayahs = sMap['ayahs'] as List;
      for (final ay in ayahs) {
        final a = ay as Map<String, dynamic>;
        if (a['juz'] == juzNumber) {
          list.add({
            'surah': surahNumber,
            'ayah': a['numberInSurah'] ?? 0,
            'text': a['text'] ?? '',
            'page': a['page'],
            'juz': a['juz'],
          });
        }
      }
    }
    return list;
  }

  int getPageForAyah(int surahNumber, int ayahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return 1;
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return 1;
    final surahs = data['surahs'] as List;
    final s = surahs.firstWhere(
      (element) => (element as Map)['number'] == surahNumber,
      orElse: () => null,
    );
    if (s == null) return 1;
    final ayahs = s['ayahs'] as List;
    final a = ayahs.firstWhere(
      (element) => (element as Map)['numberInSurah'] == ayahNumber,
      orElse: () => null,
    );
    if (a == null) return 1;
    return (a as Map)['page'] as int? ?? 1;
  }

  List<Map<String, dynamic>>? _cachedPageList;

  List<Map<String, dynamic>> getPageList() {
    if (_cachedPageList != null && _cachedPageList!.isNotEmpty) {
      return _cachedPageList!;
    }
    if (!_quranAllLoaded || _quranAllData == null) return [];
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return [];
    final surahs = data['surahs'] as List;

    final Map<int, List<Map<String, dynamic>>> pageMap = {};
    for (final s in surahs) {
      final sMap = s as Map<String, dynamic>;
      final surahNumber = sMap['number'] as int;
      final surahName = sMap['englishName'] as String? ?? 'Surah $surahNumber';
      final ayahs = sMap['ayahs'] as List;
      for (final ay in ayahs) {
        final a = ay as Map<String, dynamic>;
        final p = a['page'] as int? ?? 1;
        pageMap.putIfAbsent(p, () => []).add({
          'surah': surahNumber,
          'surahName': surahName,
          'ayah': a['numberInSurah'] ?? 0,
          'juz': a['juz'] ?? 1,
        });
      }
    }

    final List<Map<String, dynamic>> result = [];
    final sortedPages = pageMap.keys.toList()..sort();
    for (final p in sortedPages) {
      final list = pageMap[p]!;
      final first = list.first;
      final last = list.last;
      final juz = first['juz'] as int? ?? 1;

      final surahNames = list.map((e) => e['surahName'] as String).toSet().toList();
      String summary;
      if (surahNames.length == 1) {
        summary = '${surahNames.first} : ${first['ayah']}-${last['ayah']} · Juz $juz';
      } else {
        summary = '${surahNames.join(", ")} · Juz $juz';
      }

      result.add({
        'page': p,
        'juz': juz,
        'surahNumber': first['surah'],
        'surahName': surahNames.first,
        'startAyah': first['ayah'],
        'endAyah': last['ayah'],
        'summary': summary,
      });
    }

    _cachedPageList = result;
    return result;
  }

  List<Map<String, dynamic>> getPageAyahs(int pageNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    final data = _quranAllData!['data'];
    if (data == null || data['surahs'] == null) return [];
    final surahs = data['surahs'] as List;
    final list = <Map<String, dynamic>>[];
    for (final s in surahs) {
      final sMap = s as Map<String, dynamic>;
      final surahNumber = sMap['number'] as int;
      final ayahs = sMap['ayahs'] as List;
      for (final ay in ayahs) {
        final a = ay as Map<String, dynamic>;
        if (a['page'] == pageNumber) {
          list.add({
            'surah': surahNumber,
            'ayah': a['numberInSurah'] ?? 0,
            'text': a['text'] ?? '',
            'page': a['page'],
            'juz': a['juz'],
          });
        }
      }
    }
    return list;
  }

  /// Panggil saat startup (di background, tidak blocking UI)
  Future<void> initCache() async {
    if (_isInitialized) return;
    
    try {
      final dir = await getApplicationDocumentsDirectory();
      _cacheDir = '${dir.path}/quran_cache';
      await Directory(_cacheDir!).create(recursive: true);
      
      // Langsung load semua cache yang sudah ada ke memory
      await _loadExistingCache();
      await loadQuranAll();
      
      _isInitialized = true;
      print('✅ Cache service initialized with ${_memCache.length} items');
      
      // Load TajweedFetcher
      await TajweedFetcher.instance.init();
      
      // Mulai background download terjemahan & tajwid jika data utama sudah ada
      startBackgroundDownload();
    } catch (e) {
      print('⚠️ Cache init error: $e');
    }
  }

  Future<void> startBackgroundDownload() async {
    if (!await isQuranAllDownloaded()) return;
    
    Future.delayed(const Duration(seconds: 5), () async {
      print('⏳ Memulai background download terjemahan & tajwid...');
      final lang = PreferencesService.instance.lang;
      await loadQuranAll();
      
      for (int s = 1; s <= 114; s++) {
        // Cek jika dibatalkan/belum diunduh (karena file bisa dihapus saat download berjalan)
        if (!await isQuranAllDownloaded()) return;
        
        // 1. Download terjemahan surah jika belum lengkap
        final expectedCount = getSurahAyahs(s).length;
        if (expectedCount > 0) {
          final isTrCached = await isAvailableOffline(s, 1, expectedCount, lang);
          if (!isTrCached) {
            await fetchSurahTranslations(s, lang);
            await Future.delayed(const Duration(milliseconds: 150));
          }
        }
        
        // 2. Download tajweed surah jika belum ada
        await TajweedFetcher.instance.ensureSurah(s);
        await Future.delayed(const Duration(milliseconds: 150));
      }
      print('✅ Selesai background download terjemahan & tajwid.');
    });
  }

  /// Load semua file cache yang sudah ada ke memory
  Future<void> _loadExistingCache() async {
    if (_cacheDir == null) return;
    
    try {
      final dir = Directory(_cacheDir!);
      if (!await dir.exists()) return;
      
      final files = await dir.list().toList();
      int loaded = 0;
      
      for (final entity in files) {
        if (entity is File && entity.path.endsWith('.json')) {
          try {
            final content = await entity.readAsString();
            final data = json.decode(content) as Map<String, dynamic>;
            final key = entity.path
                .split(RegExp(r'[/\\]'))
                .last
                .replaceAll('.json', '');
            _memCache[key] = data;
            loaded++;
          } catch (_) {}
        }
      }
      
      print('📦 Loaded $loaded cached ayats from disk');
    } catch (e) {
      print('⚠️ Error loading cache: $e');
    }
  }

  String _cacheKey(int surah, int ayah, String edition) =>
      '${surah}_${ayah}_$edition';

  String _cacheFile(String key) => '$_cacheDir/$key.json';

  /// Ambil ayat dari memory cache secara sinkron (tanpa async/network).
  AyahData? getCachedAyah(int surah, int ayah, String edition) {
    if (ayah <= 0) return null;
    final key = _cacheKey(surah, ayah, edition);
    final raw = _memCache[key];
    if (raw is Map<String, dynamic>) {
      return AyahData.fromMap(raw);
    }
    return null;
  }

  /// Ambil teks Arab secara sinkron dari cache offline (memCache atau quran_all.json).
  String? getOfflineArab(int surah, int ayah) {
    if (ayah <= 0) return null;
    final preferredLang = PreferencesService.instance.lang;
    final preferred = getCachedAyah(surah, ayah, preferredLang);
    if (preferred != null && preferred.arab.isNotEmpty) return preferred.arab;

    final indo = getCachedAyah(surah, ayah, 'id.indonesian');
    if (indo != null && indo.arab.isNotEmpty) return indo.arab;

    final prefix = '${surah}_${ayah}_';
    for (final entry in _memCache.entries) {
      if (entry.key.startsWith(prefix) && entry.value is Map) {
        final arab = (entry.value as Map)['arab'] as String?;
        if (arab != null && arab.isNotEmpty) return arab;
      }
    }

    if (_quranAllLoaded && _quranAllData != null) {
      final surahAyahs = getSurahAyahs(surah);
      for (final a in surahAyahs) {
        if (a['ayah'] == ayah) {
          final txt = a['text'] as String?;
          if (txt != null && txt.isNotEmpty) return txt;
        }
      }
    }
    return null;
  }

  /// Fetch satu ayah dengan satu edition utama.
  /// Return map berisi: text (Arab), translation, transliteration
  Future<AyahData?> fetchAyah(int surah, int ayah, String edition) async {
    if (ayah <= 0) return null;
    final key = _cacheKey(surah, ayah, edition);

    // 1. Memory cache
    if (_memCache.containsKey(key)) {
      return AyahData.fromMap(_memCache[key] as Map<String, dynamic>);
    }

    // 2. File cache
    if (_cacheDir != null) {
      final file = File(_cacheFile(key));
      if (await file.exists()) {
        try {
          final raw = await file.readAsString();
          final map = json.decode(raw) as Map<String, dynamic>;
          _memCache[key] = map;
          return AyahData.fromMap(map);
        } catch (_) {}
      }
    }

    // 3. Network — fetch arab + edition dalam satu call
    try {
      final editions = 'quran-uthmani,en.transliteration,$edition';
      final url = Uri.parse(
          'https://api.alquran.cloud/v1/ayah/$surah:$ayah/editions/$editions');
      final resp = await http.get(url).timeout(const Duration(seconds: 10));
      
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as Map<String, dynamic>;
        if (body['status'] == 'OK') {
          final edList = body['data'] as List;
          final arabText = (edList[0] as Map)['text'] as String? ?? '';
          final latinText = (edList[1] as Map)['text'] as String? ?? '';
          final trText = edList.length > 2
              ? (edList[2] as Map)['text'] as String? ?? ''
              : '';

          final map = {
            'surah': surah,
            'ayah': ayah,
            'arab': arabText,
            'latin': latinText,
            'tr': trText,
            'edition': edition,
          };
          _memCache[key] = map;

          // Simpan ke file cache untuk offline nanti
          if (_cacheDir != null) {
            try {
              await File(_cacheFile(key)).writeAsString(json.encode(map));
            } catch (_) {}
          }
          return AyahData.fromMap(map);
        }
      }
    } catch (e) {
      print('⚠️ Network error for $surah:$ayah: $e');
    }

    return null;
  }

  /// Cek apakah data tersedia offline untuk item tertentu
  Future<bool> isAvailableOffline(int surah, int fromAyah, int toAyah, String edition) async {
    for (int a = fromAyah; a <= toAyah; a++) {
      final key = _cacheKey(surah, a, edition);
      if (!_memCache.containsKey(key)) {
        if (_cacheDir == null) return false;
        final file = File(_cacheFile(key));
        if (!await file.exists()) return false;
      }
    }
    return true;
  }

  /// Pre-cache semua ayat ruqyah untuk offline
  Future<void> preCacheRuqyah(
      List<Map<String, dynamic>> ruqyahList, String edition,
      {void Function(int done, int total)? onProgress}) async {
    int done = 0;
    int total = 0;
    
    // Hitung total ayat yang perlu di-cache
    for (final item in ruqyahList) {
      final from = item['from'] as int;
      final to = item['to'] as int;
      total += (to - from + 1);
    }

    print('🔄 Pre-caching $total ayats...');
    
    for (final item in ruqyahList) {
      final surah = item['surah'] as int;
      final from = item['from'] as int;
      final to = item['to'] as int;

      for (int a = from; a <= to; a++) {
        await fetchAyah(surah, a, edition);
        done++;
        onProgress?.call(done, total);
        
        // Update progress setiap 10 ayat
        if (done % 10 == 0) {
          print('⏳ Pre-cache progress: $done/$total');
        }
      }
    }
    
    print('✅ Pre-caching complete! ${_memCache.length} ayats in cache');
  }

  /// Bulk fetch all translations for a surah.
  Future<List<AyahData>> fetchSurahTranslations(int surah, String edition) async {
    final List<AyahData> result = [];
    final expectedCount = getSurahAyahs(surah).length;
    if (expectedCount == 0) return [];

    // Check if all are already in cache
    bool allCached = true;
    for (int a = 1; a <= expectedCount; a++) {
      final key = _cacheKey(surah, a, edition);
      if (!_memCache.containsKey(key)) {
        if (_cacheDir != null) {
          final file = File(_cacheFile(key));
          if (!await file.exists()) {
            allCached = false;
            break;
          }
        } else {
          allCached = false;
          break;
        }
      }
    }

    if (allCached) {
      for (int a = 1; a <= expectedCount; a++) {
        final key = _cacheKey(surah, a, edition);
        if (_memCache.containsKey(key)) {
          result.add(AyahData.fromMap(_memCache[key] as Map<String, dynamic>));
        } else if (_cacheDir != null) {
          try {
            final raw = await File(_cacheFile(key)).readAsString();
            final map = json.decode(raw) as Map<String, dynamic>;
            _memCache[key] = map;
            result.add(AyahData.fromMap(map));
          } catch (_) {}
        }
      }
      return result;
    }

    // Fetch bulk from network
    try {
      final editions = 'quran-uthmani,en.transliteration,$edition';
      final url = Uri.parse('https://api.alquran.cloud/v1/surah/$surah/editions/$editions');
      final resp = await http.get(url).timeout(const Duration(seconds: 25));
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as Map<String, dynamic>;
        if (body['status'] == 'OK') {
          final edList = body['data'] as List;
          final arabAyahs = (edList[0] as Map)['ayahs'] as List;
          final latinAyahs = (edList[1] as Map)['ayahs'] as List;
          final trAyahs = edList.length > 2 ? (edList[2] as Map)['ayahs'] as List : [];

          for (int i = 0; i < arabAyahs.length; i++) {
            final aNum = (arabAyahs[i] as Map)['numberInSurah'] as int;
            final arabText = (arabAyahs[i] as Map)['text'] as String? ?? '';
            final latinText = i < latinAyahs.length ? ((latinAyahs[i] as Map)['text'] as String? ?? '') : '';
            final trText = i < trAyahs.length ? ((trAyahs[i] as Map)['text'] as String? ?? '') : '';

            final map = {
              'surah': surah,
              'ayah': aNum,
              'arab': arabText,
              'latin': latinText,
              'tr': trText,
              'edition': edition,
            };

            final key = _cacheKey(surah, aNum, edition);
            _memCache[key] = map;
            if (_cacheDir != null) {
              try {
                await File(_cacheFile(key)).writeAsString(json.encode(map));
              } catch (_) {}
            }
            result.add(AyahData.fromMap(map));
          }
          return result;
        }
      }
    } catch (e) {
      print('⚠️ Network error fetching surah $surah translation: $e');
    }

    return [];
  }

  /// Bulk fetch all translations for a juz.
  Future<List<AyahData>> fetchJuzTranslations(int juz, String edition) async {
    final ayahs = getJuzAyahs(juz);
    if (ayahs.isEmpty) return [];

    final surahNumbers = ayahs.map((a) => a['surah'] as int).toSet().toList();
    for (final s in surahNumbers) {
      await fetchSurahTranslations(s, edition);
    }

    final List<AyahData> result = [];
    for (final a in ayahs) {
      final s = a['surah'] as int;
      final ay = a['ayah'] as int;
      final key = _cacheKey(s, ay, edition);
      if (_memCache.containsKey(key)) {
        result.add(AyahData.fromMap(_memCache[key] as Map<String, dynamic>));
      } else if (_cacheDir != null) {
        final file = File(_cacheFile(key));
        if (await file.exists()) {
          try {
            final raw = await file.readAsString();
            final map = json.decode(raw) as Map<String, dynamic>;
            _memCache[key] = map;
            result.add(AyahData.fromMap(map));
          } catch (_) {}
        }
      }
    }
    return result;
  }

  /// Hapus semua cache
  Future<void> clearCache() async {
    _memCache.clear();
    _isInitialized = false;
    if (_cacheDir != null) {
      final dir = Directory(_cacheDir!);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
        await dir.create(recursive: true);
      }
    }
    print('🗑️ Cache cleared');
  }
  
  /// Get cache stats (untuk debug)
  Map<String, dynamic> getCacheStats() {
    return {
      'memoryCacheSize': _memCache.length,
      'isInitialized': _isInitialized,
      'cacheDir': _cacheDir,
    };
  }
}

class AyahData {
  final int surah;
  final int ayah;
  final String arab;
  final String latin;
  final String tr;

  AyahData({
    required this.surah,
    required this.ayah,
    required this.arab,
    required this.latin,
    required this.tr,
  });

  factory AyahData.fromMap(Map<String, dynamic> m) => AyahData(
        surah: (m['surah'] as num).toInt(),
        ayah: (m['ayah'] as num).toInt(),
        arab: m['arab'] as String? ?? '',
        latin: m['latin'] as String? ?? '',
        tr: m['tr'] as String? ?? '',
      );
}

class TajweedFetcher {
  TajweedFetcher._();
  static final TajweedFetcher instance = TajweedFetcher._();

  final Map<int, Map<int, String>> _cache = {}; // surah -> {ayah: rawTaggedText}
  final Map<int, Future<void>> _inFlight = {};
  String? _cacheDir;
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      _cacheDir = '${dir.path}/tajweed_cache';
      await Directory(_cacheDir!).create(recursive: true);
      _isInitialized = true;
    } catch (e) {
      print('⚠️ Tajweed init error: $e');
    }
  }

  bool hasSurah(int surah) => _cache.containsKey(surah);

  String? getAyahTagged(int surah, int ayah) => _cache[surah]?[ayah];

  Future<void> ensureSurah(int surah) async {
    await init();
    if (_cache.containsKey(surah)) return;
    
    // Check file cache first
    if (_cacheDir != null) {
      final file = File('$_cacheDir/tajweed_$surah.json');
      if (await file.exists()) {
        try {
          final content = await file.readAsString();
          final rawMap = jsonDecode(content) as Map<String, dynamic>;
          final map = rawMap.map((key, value) => MapEntry(int.parse(key), value as String));
          _cache[surah] = map;
          return;
        } catch (_) {}
      }
    }
    
    return _inFlight.putIfAbsent(surah, () => _fetchSurah(surah));
  }

  Future<void> _fetchSurah(int surah) async {
    try {
      final res = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surah/quran-tajweed'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body);
      final ayahs = (data['data']['ayahs'] as List);
      final map = <int, String>{};
      for (final a in ayahs) {
        final num = a['numberInSurah'];
        final txt = a['text'];
        if (num is int && txt is String) {
          map[num] = txt;
        }
      }
      _cache[surah] = map;
      
      // Save to file cache
      if (_cacheDir != null) {
        final file = File('$_cacheDir/tajweed_$surah.json');
        final rawMap = map.map((key, value) => MapEntry(key.toString(), value));
        await file.writeAsString(jsonEncode(rawMap));
      }
    } catch (_) {
      // gagal fetch (mis. offline) -> biarkan, nanti fallback ke teks polos
    } finally {
      _inFlight.remove(surah);
    }
  }
}