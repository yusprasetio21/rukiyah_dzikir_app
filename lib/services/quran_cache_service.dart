// lib/services/quran_cache_service.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute, debugPrint, kDebugMode;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'preferences_service.dart';

/// Cache ayat Al-Quran ke file lokal secara on-demand & hemat memori.
/// Tidak melakukan bulk-load ribuan file maupun quran_all.json saat app startup.
class QuranCacheService {
  QuranCacheService._();
  static final instance = QuranCacheService._();

  final _memCache = <String, dynamic>{};
  Map<String, dynamic> get memCache => _memCache;

  String? _cacheDir;
  Future<void>? _cacheDirFuture;
  bool _isInitialized = false;
  bool _lowMemoryMode = false;
  int _maxMemoryCacheItems = 600;
  bool _backgroundDownloadScheduled = false;

  Map<String, dynamic>? _quranAllData;
  bool _quranAllLoaded = false;
  Future<void>? _loadQuranAllFuture;

  // Indeks O(1) yang dibangun sekali saat quran_all.json dimuat (saat tab Al-Quran dibuka)
  final Map<int, Map<String, dynamic>> _surahByNumber = {};
  final Map<int, List<Map<String, dynamic>>> _ayahsByPage = {};
  List<Map<String, dynamic>>? _cachedSurahList;
  List<Map<String, dynamic>>? _cachedPageList;

  Future<String> getQuranAllPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/quran_all.json';
  }

  Future<bool> isQuranAllDownloaded() async {
    final file = File(await getQuranAllPath());
    return file.exists();
  }

  Future<String?> _ensureCacheDir() async {
    if (_cacheDir != null) return _cacheDir;
    _cacheDirFuture ??= () async {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final path = '${dir.path}/quran_cache';
        await Directory(path).create(recursive: true);
        _cacheDir = path;
      } catch (e) {
        if (kDebugMode) debugPrint('⚠️ Cache dir error: $e');
      } finally {
        _cacheDirFuture = null;
      }
    }();
    await _cacheDirFuture;
    return _cacheDir;
  }

  Future<void> downloadQuranAll({
    void Function(double progress)? onProgress,
  }) async {
    final file = File(await getQuranAllPath());
    final client = http.Client();
    try {
      final request = http.Request(
        'GET',
        Uri.parse('https://api.alquran.cloud/v1/quran/quran-uthmani'),
      );
      final response = await client.send(request);
      final total = response.contentLength ?? 1800000;
      int downloaded = 0;
      final bytes = <int>[];

      await for (final chunk in response.stream) {
        bytes.addAll(chunk);
        downloaded += chunk.length;
        if (onProgress != null) {
          onProgress((downloaded / total).clamp(0.0, 1.0));
        }
      }

      await file.writeAsBytes(bytes);
      final decoded = await compute(_decodeBytesJsonStatic, bytes);
      _setQuranAllData(decoded);
    } finally {
      client.close();
    }
  }

  Future<void> loadQuranAll() async {
    if (_quranAllLoaded && _quranAllData != null) return;
    if (_loadQuranAllFuture != null) {
      await _loadQuranAllFuture;
      return;
    }

    _loadQuranAllFuture = () async {
      try {
        final file = File(await getQuranAllPath());
        if (await file.exists()) {
          final decoded = await compute(_decodeFileJsonStatic, file.path);
          if (decoded != null) {
            _setQuranAllData(decoded);
          }
        }
      } catch (e) {
        if (kDebugMode) debugPrint('⚠️ Error loading quran_all.json: $e');
      } finally {
        _loadQuranAllFuture = null;
      }
    }();

    await _loadQuranAllFuture;
  }

  static Map<String, dynamic>? _decodeFileJsonStatic(String path) {
    try {
      final content = File(path).readAsStringSync();
      return json.decode(content) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _decodeBytesJsonStatic(List<int> bytes) {
    final raw = utf8.decode(bytes);
    return json.decode(raw) as Map<String, dynamic>;
  }

  void _setQuranAllData(Map<String, dynamic> decoded) {
    _quranAllData = decoded;
    _quranAllLoaded = true;
    _rebuildQuranIndexes();
  }

  void _rebuildQuranIndexes() {
    _surahByNumber.clear();
    _ayahsByPage.clear();
    _cachedSurahList = null;
    _cachedPageList = null;

    final data = _quranAllData?['data'];
    if (data == null || data['surahs'] == null) return;
    final surahs = data['surahs'] as List;

    final surahList = <Map<String, dynamic>>[];
    final pageMetaMap = <int, List<Map<String, dynamic>>>{};

    for (final s in surahs) {
      final sMap = s as Map<String, dynamic>;
      final surahNumber = sMap['number'] as int;
      final surahName =
          sMap['englishName'] as String? ?? 'Surah $surahNumber';
      final ayahs = sMap['ayahs'] as List;

      _surahByNumber[surahNumber] = sMap;
      surahList.add({
        'number': surahNumber,
        'name': sMap['name'],
        'englishName': surahName,
        'englishNameTranslation': sMap['englishNameTranslation'],
        'numberOfAyahs': ayahs.length,
      });

      for (final ay in ayahs) {
        final a = ay as Map<String, dynamic>;
        final p = a['page'] as int? ?? 1;
        final ayahNum = a['numberInSurah'] ?? 0;
        final juzNum = a['juz'] ?? 1;

        _ayahsByPage.putIfAbsent(p, () => []).add({
          'surah': surahNumber,
          'ayah': ayahNum,
          'text': a['text'] ?? '',
          'page': p,
          'juz': juzNum,
        });

        pageMetaMap.putIfAbsent(p, () => []).add({
          'surah': surahNumber,
          'surahName': surahName,
          'ayah': ayahNum,
          'juz': juzNum,
        });
      }
    }

    _cachedSurahList = surahList;

    final pageResult = <Map<String, dynamic>>[];
    final sortedPages = pageMetaMap.keys.toList()..sort();
    for (final p in sortedPages) {
      final list = pageMetaMap[p]!;
      final first = list.first;
      final last = list.last;
      final juz = first['juz'] as int? ?? 1;

      final surahNames =
          list.map((e) => e['surahName'] as String).toSet().toList();
      final summary = surahNames.length == 1
          ? '${surahNames.first} : ${first['ayah']}-${last['ayah']} · Juz $juz'
          : '${surahNames.join(", ")} · Juz $juz';

      pageResult.add({
        'page': p,
        'juz': juz,
        'surahNumber': first['surah'],
        'surahName': surahNames.first,
        'startAyah': first['ayah'],
        'endAyah': last['ayah'],
        'summary': summary,
      });
    }
    _cachedPageList = pageResult;
  }

  List<Map<String, dynamic>> getSurahList() {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    if (_cachedSurahList != null) return _cachedSurahList!;
    _rebuildQuranIndexes();
    return _cachedSurahList ?? [];
  }

  String getSurahName(int surahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return 'Surah $surahNumber';
    final s = _surahByNumber[surahNumber];
    if (s == null) return 'Surah $surahNumber';
    return s['englishName'] as String? ?? 'Surah $surahNumber';
  }

  String getSurahArabicName(int surahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return '';
    final s = _surahByNumber[surahNumber];
    if (s == null) return '';
    return s['name'] as String? ?? '';
  }

  int getJuzForAyah(int surahNumber, int ayahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return 1;
    final s = _surahByNumber[surahNumber];
    if (s == null) return 1;
    final ayahs = s['ayahs'] as List;
    for (final item in ayahs) {
      final m = item as Map;
      if (m['numberInSurah'] == ayahNumber) {
        return m['juz'] as int? ?? 1;
      }
    }
    return 1;
  }

  List<Map<String, dynamic>> getSurahAyahs(int surahNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    final s = _surahByNumber[surahNumber];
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
    final s = _surahByNumber[surahNumber];
    if (s == null) return 1;
    final ayahs = s['ayahs'] as List;
    for (final item in ayahs) {
      final m = item as Map;
      if (m['numberInSurah'] == ayahNumber) {
        return m['page'] as int? ?? 1;
      }
    }
    return 1;
  }

  List<Map<String, dynamic>> getPageList() {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    if (_cachedPageList != null) return _cachedPageList!;
    _rebuildQuranIndexes();
    return _cachedPageList ?? [];
  }

  List<Map<String, dynamic>> getPageAyahs(int pageNumber) {
    if (!_quranAllLoaded || _quranAllData == null) return [];
    return _ayahsByPage[pageNumber] ?? [];
  }

  /// Inisialisasi ringan saat startup: hanya siapkan direktori cache & batas LRU.
  /// File JSON dibaca on-demand per ayat, dan quran_all.json hanya dimuat saat tab Al-Quran dibuka.
  Future<void> initCache({bool lowMemoryMode = false}) async {
    _lowMemoryMode = lowMemoryMode;
    _maxMemoryCacheItems = lowMemoryMode ? 150 : 600;
    if (_memCache.length > _maxMemoryCacheItems) {
      _trimMemoryCache();
    }

    if (_isInitialized) return;

    try {
      await _ensureCacheDir();
      await TajweedFetcher.instance.init(lowMemoryMode: lowMemoryMode);
      _isInitialized = true;

      if (kDebugMode) {
        debugPrint(
          '✅ Cache service initialized (lazy, lowMem=$_lowMemoryMode, cap=$_maxMemoryCacheItems)',
        );
      }

      if (!_lowMemoryMode) {
        startBackgroundDownload();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ Cache init error: $e');
    }
  }

  Future<void> startBackgroundDownload() async {
    if (_lowMemoryMode || _backgroundDownloadScheduled) return;
    if (!await isQuranAllDownloaded()) return;
    _backgroundDownloadScheduled = true;

    Future.delayed(const Duration(seconds: 8), () async {
      if (_lowMemoryMode) return;
      if (kDebugMode) {
        debugPrint('⏳ Memulai background download terjemahan & tajwid...');
      }
      final lang = PreferencesService.instance.lang;
      await loadQuranAll();

      for (int s = 1; s <= 114; s++) {
        if (!await isQuranAllDownloaded()) return;
        if (_lowMemoryMode) return;

        final expectedCount = getSurahAyahs(s).length;
        if (expectedCount > 0) {
          final isTrCached = await isAvailableOffline(s, 1, expectedCount, lang);
          if (!isTrCached) {
            await fetchSurahTranslations(s, lang);
            await Future.delayed(const Duration(milliseconds: 150));
          }
        }

        await TajweedFetcher.instance.ensureSurah(s);
        await Future.delayed(const Duration(milliseconds: 150));
      }
      if (kDebugMode) {
        debugPrint('✅ Selesai background download terjemahan & tajwid.');
      }
    });
  }

  void _putMemCache(String key, Map<String, dynamic> map) {
    _memCache.remove(key);
    _memCache[key] = map;
    if (_memCache.length > _maxMemoryCacheItems) {
      _trimMemoryCache();
    }
  }

  void _touchMemCache(String key) {
    final val = _memCache.remove(key);
    if (val != null) {
      _memCache[key] = val;
    }
  }

  void _trimMemoryCache() {
    if (_memCache.length <= _maxMemoryCacheItems) return;
    final toRemove = _memCache.length - _maxMemoryCacheItems;
    final keys = _memCache.keys.take(toRemove).toList();
    for (final k in keys) {
      _memCache.remove(k);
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
      final s = _surahByNumber[surah];
      if (s != null) {
        final ayahs = s['ayahs'] as List;
        for (final item in ayahs) {
          final a = item as Map;
          if (a['numberInSurah'] == ayah) {
            final txt = a['text'] as String?;
            if (txt != null && txt.isNotEmpty) return txt;
            break;
          }
        }
      }
    }
    return null;
  }

  /// Fetch satu ayah dengan satu edition utama (memory -> disk -> network).
  Future<AyahData?> fetchAyah(int surah, int ayah, String edition) async {
    if (ayah <= 0) return null;
    final key = _cacheKey(surah, ayah, edition);

    // 1. Memory cache
    if (_memCache.containsKey(key)) {
      _touchMemCache(key);
      return AyahData.fromMap(_memCache[key] as Map<String, dynamic>);
    }

    // 2. File cache (pastikan _cacheDir sudah siap meski dipanggil lebih awal)
    final cacheDir = await _ensureCacheDir();
    if (cacheDir != null) {
      final file = File(_cacheFile(key));
      if (await file.exists()) {
        try {
          final raw = await file.readAsString();
          final map = json.decode(raw) as Map<String, dynamic>;
          _putMemCache(key, map);
          return AyahData.fromMap(map);
        } catch (_) {}
      }
    }

    // 3. Network — fetch arab + edition dalam satu call
    try {
      final editions = 'quran-uthmani,en.transliteration,$edition';
      final url = Uri.parse(
        'https://api.alquran.cloud/v1/ayah/$surah:$ayah/editions/$editions',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 15));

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
          _putMemCache(key, map);

          if (cacheDir != null) {
            try {
              await File(_cacheFile(key)).writeAsString(json.encode(map));
            } catch (_) {}
          }
          return AyahData.fromMap(map);
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ Network error for $surah:$ayah: $e');
    }

    return null;
  }

  /// Cek apakah data tersedia offline untuk item tertentu
  Future<bool> isAvailableOffline(
    int surah,
    int fromAyah,
    int toAyah,
    String edition,
  ) async {
    final cacheDir = await _ensureCacheDir();
    for (int a = fromAyah; a <= toAyah; a++) {
      final key = _cacheKey(surah, a, edition);
      if (!_memCache.containsKey(key)) {
        if (cacheDir == null) return false;
        final file = File(_cacheFile(key));
        if (!await file.exists()) return false;
      }
    }
    return true;
  }

  /// Pre-cache semua ayat ruqyah untuk offline (dilewati di low-memory device)
  Future<void> preCacheRuqyah(
    List<Map<String, dynamic>> ruqyahList,
    String edition, {
    void Function(int done, int total)? onProgress,
  }) async {
    if (_lowMemoryMode) return;

    int done = 0;
    int total = 0;
    for (final item in ruqyahList) {
      final from = item['from'] as int;
      final to = item['to'] as int;
      total += (to - from + 1);
    }

    for (final item in ruqyahList) {
      final surah = item['surah'] as int;
      final from = item['from'] as int;
      final to = item['to'] as int;

      for (int a = from; a <= to; a++) {
        await fetchAyah(surah, a, edition);
        done++;
        onProgress?.call(done, total);
      }
    }
  }

  /// Bulk fetch all translations for a surah.
  Future<List<AyahData>> fetchSurahTranslations(
    int surah,
    String edition,
  ) async {
    final List<AyahData> result = [];
    final expectedCount = getSurahAyahs(surah).length;
    if (expectedCount == 0) return [];

    final cacheDir = await _ensureCacheDir();

    // Check if all are already in cache
    bool allCached = true;
    for (int a = 1; a <= expectedCount; a++) {
      final key = _cacheKey(surah, a, edition);
      if (!_memCache.containsKey(key)) {
        if (cacheDir != null) {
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
          _touchMemCache(key);
          result.add(AyahData.fromMap(_memCache[key] as Map<String, dynamic>));
        } else if (cacheDir != null) {
          try {
            final raw = await File(_cacheFile(key)).readAsString();
            final map = json.decode(raw) as Map<String, dynamic>;
            _putMemCache(key, map);
            result.add(AyahData.fromMap(map));
          } catch (_) {}
        }
      }
      return result;
    }

    // Fetch bulk from network
    try {
      final editions = 'quran-uthmani,en.transliteration,$edition';
      final url = Uri.parse(
        'https://api.alquran.cloud/v1/surah/$surah/editions/$editions',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 30));
      if (resp.statusCode == 200) {
        final body = json.decode(resp.body) as Map<String, dynamic>;
        if (body['status'] == 'OK') {
          final edList = body['data'] as List;
          final arabAyahs = (edList[0] as Map)['ayahs'] as List;
          final latinAyahs = (edList[1] as Map)['ayahs'] as List;
          final trAyahs =
              edList.length > 2 ? (edList[2] as Map)['ayahs'] as List : [];

          for (int i = 0; i < arabAyahs.length; i++) {
            final aNum = (arabAyahs[i] as Map)['numberInSurah'] as int;
            final arabText = (arabAyahs[i] as Map)['text'] as String? ?? '';
            final latinText = i < latinAyahs.length
                ? ((latinAyahs[i] as Map)['text'] as String? ?? '')
                : '';
            final trText = i < trAyahs.length
                ? ((trAyahs[i] as Map)['text'] as String? ?? '')
                : '';

            final map = {
              'surah': surah,
              'ayah': aNum,
              'arab': arabText,
              'latin': latinText,
              'tr': trText,
              'edition': edition,
            };

            final key = _cacheKey(surah, aNum, edition);
            _putMemCache(key, map);

            if (cacheDir != null) {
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
      if (kDebugMode) {
        debugPrint('⚠️ Network error fetching surah $surah translation: $e');
      }
    }

    return [];
  }

  /// Bulk fetch all translations for a juz.
  Future<List<AyahData>> fetchJuzTranslations(int juz, String edition) async {
    final ayahs = getJuzAyahs(juz);
    if (ayahs.isEmpty) return [];

    final cacheDir = await _ensureCacheDir();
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
      } else if (cacheDir != null) {
        final file = File(_cacheFile(key));
        if (await file.exists()) {
          try {
            final raw = await file.readAsString();
            final map = json.decode(raw) as Map<String, dynamic>;
            _putMemCache(key, map);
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
    _backgroundDownloadScheduled = false;
    _quranAllData = null;
    _quranAllLoaded = false;
    _surahByNumber.clear();
    _ayahsByPage.clear();
    _cachedSurahList = null;
    _cachedPageList = null;
    if (_cacheDir != null) {
      final dir = Directory(_cacheDir!);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
        await dir.create(recursive: true);
      }
    }
  }

  /// Get cache stats (untuk debug)
  Map<String, dynamic> getCacheStats() {
    return {
      'memoryCacheSize': _memCache.length,
      'isInitialized': _isInitialized,
      'cacheDir': _cacheDir,
      'lowMemoryMode': _lowMemoryMode,
      'maxMemoryCacheItems': _maxMemoryCacheItems,
      'quranAllLoaded': _quranAllLoaded,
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
  int _maxCachedSurahs = 24;

  Future<void> init({bool lowMemoryMode = false}) async {
    _maxCachedSurahs = lowMemoryMode ? 8 : 24;
    if (_isInitialized) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      _cacheDir = '${dir.path}/tajweed_cache';
      await Directory(_cacheDir!).create(recursive: true);
      _isInitialized = true;
    } catch (e) {
      if (kDebugMode) debugPrint('⚠️ Tajweed init error: $e');
    }
  }

  void _putSurahCache(int surah, Map<int, String> map) {
    _cache.remove(surah);
    _cache[surah] = map;
    while (_cache.length > _maxCachedSurahs) {
      _cache.remove(_cache.keys.first);
    }
  }

  bool hasSurah(int surah) => _cache.containsKey(surah);

  String? getAyahTagged(int surah, int ayah) => _cache[surah]?[ayah];

  Future<void> ensureSurah(int surah) async {
    await init();
    if (_cache.containsKey(surah)) {
      final existing = _cache.remove(surah);
      if (existing != null) _cache[surah] = existing;
      return;
    }

    // Check file cache first
    if (_cacheDir != null) {
      final file = File('$_cacheDir/tajweed_$surah.json');
      if (await file.exists()) {
        try {
          final content = await file.readAsString();
          final rawMap = jsonDecode(content) as Map<String, dynamic>;
          final map =
              rawMap.map((key, value) => MapEntry(int.parse(key), value as String));
          _putSurahCache(surah, map);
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
          .timeout(const Duration(seconds: 20));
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
      _putSurahCache(surah, map);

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
