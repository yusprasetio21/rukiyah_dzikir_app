// lib/services/preferences_service.dart
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService._();
  static final instance = PreferencesService._();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _migrateLegacyLastReadIfNeeded();
  }

  // Theme
  String get theme => _prefs.getString('theme') ?? 'light';
  Future<void> saveTheme(String v) => _prefs.setString('theme', v);

  // Font size
  String get fontSize => _prefs.getString('fontSize') ?? 'M';
  Future<void> saveFontSize(String v) => _prefs.setString('fontSize', v);

  // Lang
  String get lang => _prefs.getString('lang') ?? 'id.indonesian';
  Future<void> saveLang(String v) => _prefs.setString('lang', v);

  // Reciter
  String get reciter => _prefs.getString('reciter') ?? 'ar.alafasy';
  Future<void> saveReciter(String v) => _prefs.setString('reciter', v);

  // Dzikir counters - simpan sebagai JSON string
  Map<String, int> getDzikirCounters(String type) {
    final raw = _prefs.getString('dz_$type') ?? '{}';
    final map = <String, int>{};
    try {
      final parts = raw.replaceAll('{', '').replaceAll('}', '').split(',');
      for (final p in parts) {
        final kv = p.trim().split(':');
        if (kv.length == 2) map[kv[0].trim()] = int.tryParse(kv[1].trim()) ?? 0;
      }
    } catch (_) {}
    return map;
  }

  Future<void> saveDzikirCounters(String type, Map<String, int> counters) async {
    final raw = '{${counters.entries.map((e) => '${e.key}:${e.value}').join(',')}}';
    await _prefs.setString('dz_$type', raw);
  }

  // Notes
  String get notesRaw => _prefs.getString('notes') ?? '[]';
  Future<void> saveNotesRaw(String v) => _prefs.setString('notes', v);

  // Audio track index
  int get lastAudioTrack => _prefs.getInt('audioTrack') ?? 0;
  Future<void> saveAudioTrack(int v) => _prefs.setInt('audioTrack', v);

  // ============ MUSHAF BOOKMARKS (3 SEPARATE DATABASES) ============
  // 1. Database Bookmark Surah: key format "surah:ayah"
  List<String> get bookmarksSurah =>
      _prefs.getStringList('bookmarks_surah') ?? _prefs.getStringList('bookmarks') ?? [];
  Future<void> saveBookmarksSurah(List<String> v) =>
      _prefs.setStringList('bookmarks_surah', v);
  bool isSurahBookmarked(int surah, int ayah) =>
      bookmarksSurah.contains('$surah:$ayah');
  Future<void> toggleBookmarkSurah(int surah, int ayah) async {
    final key = '$surah:$ayah';
    final b = List<String>.from(bookmarksSurah);
    if (b.contains(key)) {
      b.remove(key);
    } else {
      b.add(key);
    }
    await saveBookmarksSurah(b);
  }

  // 2. Database Bookmark Pages / Halaman: key format "page:surah:ayah"
  List<String> get bookmarksPage =>
      _prefs.getStringList('bookmarks_page') ?? [];
  Future<void> saveBookmarksPage(List<String> v) =>
      _prefs.setStringList('bookmarks_page', v);
  bool isPageBookmarked(int page, int surah, int ayah) =>
      bookmarksPage.contains('$page:$surah:$ayah');
  Future<void> toggleBookmarkPage(int page, int surah, int ayah) async {
    final key = '$page:$surah:$ayah';
    final b = List<String>.from(bookmarksPage);
    if (b.contains(key)) {
      b.remove(key);
    } else {
      b.add(key);
    }
    await saveBookmarksPage(b);
  }

  // 3. Database Bookmark Juz: key format "juz:surah:ayah"
  List<String> get bookmarksJuz =>
      _prefs.getStringList('bookmarks_juz') ?? [];
  Future<void> saveBookmarksJuz(List<String> v) =>
      _prefs.setStringList('bookmarks_juz', v);
  bool isJuzBookmarked(int juz, int surah, int ayah) =>
      bookmarksJuz.contains('$juz:$surah:$ayah');
  Future<void> toggleBookmarkJuz(int juz, int surah, int ayah) async {
    final key = '$juz:$surah:$ayah';
    final b = List<String>.from(bookmarksJuz);
    if (b.contains(key)) {
      b.remove(key);
    } else {
      b.add(key);
    }
    await saveBookmarksJuz(b);
  }

  // Legacy fallback for general bookmarks getter
  List<String> get bookmarks => bookmarksSurah;
  Future<void> saveBookmarks(List<String> v) => saveBookmarksSurah(v);
  bool isBookmarked(String key) => bookmarks.contains(key);
  Future<void> toggleBookmark(String key) async {
    final parts = key.split(':');
    final s = int.tryParse(parts[0]) ?? 1;
    final a = int.tryParse(parts.length > 1 ? parts[1] : '1') ?? 1;
    await toggleBookmarkSurah(s, a);
  }

  // ============ MUSHAF LAST READ (3 SEPARATE INDEPENDENT DATABASES) ============
  static const String _kLastReadSurahKey = 'lastRead_surah';
  static const String _kLastReadPageKey = 'lastRead_page';
  static const String _kLastReadJuzKey = 'lastRead_juz';
  static const String _kLastReadMigratedKey = 'lastRead_split_v2';

  Future<void> _migrateLegacyLastReadIfNeeded() async {
    if (_prefs.getBool(_kLastReadMigratedKey) ?? false) return;
    final legacyRaw = _prefs.getString('lastRead');
    if (legacyRaw != null && legacyRaw.isNotEmpty) {
      for (final chunk in legacyRaw.split(';;')) {
        final trimmed = chunk.trim();
        if (trimmed.isEmpty) continue;
        final parts = trimmed.split(':');
        if (trimmed.startsWith('s:') && parts.length >= 3) {
          final s = int.tryParse(parts[1]);
          final a = int.tryParse(parts[2]);
          if (s != null && a != null && _prefs.getString(_kLastReadSurahKey) == null) {
            await _prefs.setString(_kLastReadSurahKey, '$s:$a');
          }
        } else if (trimmed.startsWith('p:') && parts.length >= 4) {
          final p = int.tryParse(parts[1]);
          final s = int.tryParse(parts[2]);
          final a = int.tryParse(parts[3]);
          if (p != null && s != null && a != null && _prefs.getString(_kLastReadPageKey) == null) {
            await _prefs.setString(_kLastReadPageKey, '$p:$s:$a');
          }
        } else if (trimmed.startsWith('j:') && parts.length >= 4) {
          final j = int.tryParse(parts[1]);
          final s = int.tryParse(parts[2]);
          final a = int.tryParse(parts[3]);
          if (j != null && s != null && a != null && _prefs.getString(_kLastReadJuzKey) == null) {
            await _prefs.setString(_kLastReadJuzKey, '$j:$s:$a');
          }
        } else if (parts.length == 2 || (parts.length == 3 && parts[2] == 'surah')) {
          final s = int.tryParse(parts[0]);
          final a = int.tryParse(parts[1]);
          if (s != null && a != null && _prefs.getString(_kLastReadSurahKey) == null) {
            await _prefs.setString(_kLastReadSurahKey, '$s:$a');
          }
        } else if (parts.length == 4 && parts[2] == 'juz') {
          final s = int.tryParse(parts[0]);
          final a = int.tryParse(parts[1]);
          final j = int.tryParse(parts[3]);
          if (s != null && a != null && j != null && _prefs.getString(_kLastReadJuzKey) == null) {
            await _prefs.setString(_kLastReadJuzKey, '$j:$s:$a');
          }
        }
      }
    }
    await _prefs.setBool(_kLastReadMigratedKey, true);
  }

  // 1. Database Terakhir Dibaca Surah: format "surah:ayah"
  ({int surah, int ayah})? get lastReadSurah {
    final raw = _prefs.getString(_kLastReadSurahKey);
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length < 2) return null;
    final s = int.tryParse(parts[0]);
    final a = int.tryParse(parts[1]);
    if (s == null || a == null) return null;
    return (surah: s, ayah: a);
  }

  Future<void> saveLastReadSurah(int surah, int ayah) =>
      _prefs.setString(_kLastReadSurahKey, '$surah:$ayah');

  Future<void> clearLastReadSurah() => _prefs.remove(_kLastReadSurahKey);

  // 2. Database Terakhir Dibaca Pages: format "page:surah:ayah"
  ({int page, int surah, int ayah})? get lastReadPage {
    final raw = _prefs.getString(_kLastReadPageKey);
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length < 3) return null;
    final p = int.tryParse(parts[0]);
    final s = int.tryParse(parts[1]);
    final a = int.tryParse(parts[2]);
    if (p == null || s == null || a == null) return null;
    return (page: p, surah: s, ayah: a);
  }

  Future<void> saveLastReadPage(int page, int surah, int ayah) =>
      _prefs.setString(_kLastReadPageKey, '$page:$surah:$ayah');

  Future<void> clearLastReadPage() => _prefs.remove(_kLastReadPageKey);

  // 3. Database Terakhir Dibaca Juz: format "juz:surah:ayah"
  ({int juz, int surah, int ayah})? get lastReadJuzEntry {
    final raw = _prefs.getString(_kLastReadJuzKey);
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length < 3) return null;
    final j = int.tryParse(parts[0]);
    final s = int.tryParse(parts[1]);
    final a = int.tryParse(parts[2]);
    if (j == null || s == null || a == null) return null;
    return (juz: j, surah: s, ayah: a);
  }

  Future<void> saveLastReadJuzEntry(int juz, int surah, int ayah) =>
      _prefs.setString(_kLastReadJuzKey, '$juz:$surah:$ayah');

  Future<void> clearLastReadJuzEntry() => _prefs.remove(_kLastReadJuzKey);

  Future<void> updateLastReadSurah(int surah, int ayah) =>
      saveLastReadSurah(surah, ayah);

  Future<void> updateLastReadPage(int page, int surah, int ayah) =>
      saveLastReadPage(page, surah, ayah);

  Future<void> updateLastReadJuz(int juz, int surah, int ayah) =>
      saveLastReadJuzEntry(juz, surah, ayah);

  // Last read type: "surah" or "juz"
  String get lastReadType => _prefs.getString('lastReadType') ?? 'surah';
  Future<void> saveLastReadType(String v) => _prefs.setString('lastReadType', v);

  // Last read Juz number
  int? get lastReadJuz => _prefs.getInt('lastReadJuz');
  Future<void> saveLastReadJuz(int? v) => v == null ? _prefs.remove('lastReadJuz') : _prefs.setInt('lastReadJuz', v);

  // ============ HADITH PREFERENCES ============
  List<String> get hadithBookmarks => _prefs.getStringList('hadith_bookmarks') ?? [];
  Future<void> saveHadithBookmarks(List<String> v) => _prefs.setStringList('hadith_bookmarks', v);

  bool isHadithBookmarked(String slug, int number) => hadithBookmarks.contains('$slug:$number');

  Future<void> toggleHadithBookmark(String slug, int number) async {
    final key = '$slug:$number';
    final b = List<String>.from(hadithBookmarks);
    if (b.contains(key)) {
      b.remove(key);
    } else {
      b.add(key);
    }
    await saveHadithBookmarks(b);
  }

  String? get lastReadHadith => _prefs.getString('lastReadHadith');
  Future<void> saveLastReadHadith(String slug, int number) => _prefs.setString('lastReadHadith', '$slug:$number');
}