// lib/services/hadith_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class HadithBook {
  final String slug;
  final String name;
  final String nameArabic;
  final int total;
  final double sizeMb;

  const HadithBook({
    required this.slug,
    required this.name,
    required this.nameArabic,
    required this.total,
    required this.sizeMb,
  });

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'name': name,
        'nameArabic': nameArabic,
        'total': total,
        'sizeMb': sizeMb,
      };

  factory HadithBook.fromJson(Map<String, dynamic> json) => HadithBook(
        slug: json['slug'] as String,
        name: json['name'] as String,
        nameArabic: json['nameArabic'] as String? ?? '',
        total: json['total'] as int? ?? 0,
        sizeMb: (json['sizeMb'] as num?)?.toDouble() ?? 0.0,
      );
}

class HadithItem {
  final int number;
  final String arab;
  final String id;
  final String bookSlug;

  const HadithItem({
    required this.number,
    required this.arab,
    required this.id,
    this.bookSlug = '',
  });

  factory HadithItem.fromJson(Map<String, dynamic> json, {String bookSlug = ''}) =>
      HadithItem(
        number: json['number'] as int? ?? 0,
        arab: json['arab'] as String? ?? '',
        id: json['id'] as String? ?? '',
        bookSlug: bookSlug.isNotEmpty
            ? bookSlug
            : (json['bookSlug'] as String? ?? ''),
      );

  Map<String, dynamic> toJson() => {
        'number': number,
        'arab': arab,
        'id': id,
        'bookSlug': bookSlug,
      };
}

class HadithTopic {
  final String label;
  final List<String> keywords;
  final IconData icon;

  const HadithTopic({
    required this.label,
    required this.keywords,
    required this.icon,
  });
}

class HadithService {
  HadithService._();
  static final instance = HadithService._();

  static const List<HadithBook> books = [
    HadithBook(
      slug: 'bukhari',
      name: 'Shahih Bukhari',
      nameArabic: 'صحيح البخاري',
      total: 6638,
      sizeMb: 12.64,
    ),
    HadithBook(
      slug: 'muslim',
      name: 'Shahih Muslim',
      nameArabic: 'صحيح مسلم',
      total: 4930,
      sizeMb: 11.38,
    ),
    HadithBook(
      slug: 'tirmidzi',
      name: "Jami' At-Tirmidzi",
      nameArabic: 'جامع الترمذي',
      total: 3625,
      sizeMb: 8.27,
    ),
    HadithBook(
      slug: 'abu-dawud',
      name: 'Sunan Abu Dawud',
      nameArabic: 'سنن أبي داود',
      total: 4419,
      sizeMb: 8.11,
    ),
    HadithBook(
      slug: 'nasai',
      name: "Sunan An-Nasa'i",
      nameArabic: 'سنن النسائي',
      total: 5364,
      sizeMb: 8.13,
    ),
    HadithBook(
      slug: 'ahmad',
      name: 'Musnad Ahmad',
      nameArabic: 'مسند أحمد',
      total: 4305,
      sizeMb: 7.85,
    ),
    HadithBook(
      slug: 'ibnu-majah',
      name: 'Sunan Ibnu Majah',
      nameArabic: 'سنن ابن ماجه',
      total: 4285,
      sizeMb: 6.08,
    ),
    HadithBook(
      slug: 'darimi',
      name: 'Sunan Ad-Darimi',
      nameArabic: 'سنن الدارمي',
      total: 2949,
      sizeMb: 3.79,
    ),
    HadithBook(
      slug: 'malik',
      name: "Muwatha' Malik",
      nameArabic: 'موطأ مالك',
      total: 1587,
      sizeMb: 1.99,
    ),
  ];

  static const List<HadithTopic> quickTopics = [
    HadithTopic(
      label: 'Semua',
      keywords: [],
      icon: Icons.apps,
    ),
    HadithTopic(
      label: 'Ruqyah & Penyakit',
      keywords: ['ruqyah', 'penyakit', 'obat', 'sihir', 'hasad', 'racun'],
      icon: Icons.healing,
    ),
    HadithTopic(
      label: 'Niat & Ikhlas',
      keywords: ['niat', 'ikhlas'],
      icon: Icons.favorite,
    ),
    HadithTopic(
      label: 'Dzikir & Doa',
      keywords: ['dzikir', 'doa', 'tasbih', 'istighfar', 'tahmid'],
      icon: Icons.wb_sunny,
    ),
    HadithTopic(
      label: 'Sholat & Wudhu',
      keywords: ['shalat', 'sholat', 'wudhu', 'sujud', 'ruku'],
      icon: Icons.mosque,
    ),
    HadithTopic(
      label: 'Sabar & Syukur',
      keywords: ['sabar', 'syukur', 'marah'],
      icon: Icons.spa,
    ),
    HadithTopic(
      label: 'Sedekah & Rezeki',
      keywords: ['sedekah', 'rezeki', 'infaq', 'zakat'],
      icon: Icons.volunteer_activism,
    ),
  ];

  // In-memory cache for loaded books to ensure instant UI responsiveness
  final Map<String, List<HadithItem>> _inMemoryCache = {};

  // Find book metadata by slug
  HadithBook? getBook(String slug) {
    try {
      return books.firstWhere((b) => b.slug == slug);
    } catch (_) {
      return null;
    }
  }

  // Get path to local json file
  Future<File> _getBookFile(String slug) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/hadith_$slug.json');
  }

  // Check if book is downloaded
  Future<bool> isBookDownloaded(String slug) async {
    final file = await _getBookFile(slug);
    return file.existsSync();
  }

  // Check how many books are downloaded
  Future<int> getDownloadedBooksCount() async {
    int count = 0;
    for (final b in books) {
      if (await isBookDownloaded(b.slug)) {
        count++;
      }
    }
    return count;
  }

  // Check if all 9 books are downloaded
  Future<bool> areAllBooksDownloaded() async {
    for (final b in books) {
      if (!await isBookDownloaded(b.slug)) return false;
    }
    return true;
  }

  // Get total size of downloaded files in Bytes
  Future<int> getTotalDownloadedSizeBytes() async {
    int total = 0;
    for (final b in books) {
      final file = await _getBookFile(b.slug);
      if (file.existsSync()) {
        total += await file.length();
      }
    }
    return total;
  }

  // Download a single book directly from GitHub raw data
  Future<void> downloadBook(
    String slug, {
    void Function(double progress)? onProgress,
  }) async {
    final file = await _getBookFile(slug);
    final tempFile = File('${file.path}.download');

    final url =
        'https://raw.githubusercontent.com/renomureza/hadis-api-id/main/src/data/$slug.json';

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (response.statusCode != 200) {
        throw HttpException(
            'Failed to download $slug: HTTP status ${response.statusCode}');
      }

      final contentLength = response.contentLength ?? 0;
      int downloadedBytes = 0;

      final sink = tempFile.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        downloadedBytes += chunk.length;
        if (contentLength > 0 && onProgress != null) {
          onProgress(downloadedBytes / contentLength);
        }
      }

      await sink.flush();
      await sink.close();

      // Rename temp file to destination
      if (file.existsSync()) {
        await file.delete();
      }
      await tempFile.rename(file.path);

      // Reload into memory if it was loaded before
      if (_inMemoryCache.containsKey(slug)) {
        _inMemoryCache.remove(slug);
      }
      onProgress?.call(1.0);
    } catch (e) {
      if (tempFile.existsSync()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  // Download all 9 books sequentially with comprehensive progress tracking
  Future<void> downloadAllBooks({
    void Function(
      int bookIndex,
      int totalBooks,
      String currentBookName,
      double bookProgress,
      double overallProgress,
    )? onProgress,
  }) async {
    final total = books.length;
    for (int i = 0; i < total; i++) {
      final book = books[i];
      final isDownloaded = await isBookDownloaded(book.slug);
      if (isDownloaded) {
        onProgress?.call(
          i,
          total,
          book.name,
          1.0,
          (i + 1) / total,
        );
        continue;
      }

      await downloadBook(
        book.slug,
        onProgress: (p) {
          final overall = (i + p) / total;
          onProgress?.call(i, total, book.name, p, overall);
        },
      );
    }
  }

  // Delete a downloaded book
  Future<void> deleteBook(String slug) async {
    _inMemoryCache.remove(slug);
    final file = await _getBookFile(slug);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  // Delete all downloaded books
  Future<void> deleteAllBooks() async {
    _inMemoryCache.clear();
    for (final b in books) {
      final file = await _getBookFile(b.slug);
      if (file.existsSync()) {
        await file.delete();
      }
    }
  }

  // Load all hadiths of a book
  Future<List<HadithItem>> loadBookHadiths(String slug) async {
    // 1. Check in-memory cache
    if (_inMemoryCache.containsKey(slug)) {
      return _inMemoryCache[slug]!;
    }

    // 2. Check local file
    final file = await _getBookFile(slug);
    if (file.existsSync()) {
      try {
        final content = await file.readAsString();
        final List<dynamic> decoded = json.decode(content) as List<dynamic>;
        final items = decoded
            .map((item) => HadithItem.fromJson(
                  item as Map<String, dynamic>,
                  bookSlug: slug,
                ))
            .toList();
        _inMemoryCache[slug] = items;
        return items;
      } catch (e) {
        debugPrint('Error reading local hadith file: $e');
      }
    }

    // 3. If not downloaded yet, fallback to fetching initial batch online
    try {
      final onlineItems = await fetchOnlineHadiths(slug, page: 1, limit: 50);
      return onlineItems;
    } catch (e) {
      debugPrint('Error fetching online hadiths fallback: $e');
      return [];
    }
  }

  // Fetch from live Vercel API with pagination
  Future<List<HadithItem>> fetchOnlineHadiths(
    String slug, {
    int page = 1,
    int limit = 50,
  }) async {
    final url =
        'https://hadis-api-id.vercel.app/hadith/$slug?page=$page&limit=$limit';
    final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final data = json.decode(res.body) as Map<String, dynamic>;
      final items = (data['items'] as List<dynamic>?)
              ?.map((e) =>
                  HadithItem.fromJson(e as Map<String, dynamic>, bookSlug: slug))
              .toList() ??
          [];
      return items;
    }
    return [];
  }

  // Fetch a single hadith (local first, online fallback)
  Future<HadithItem?> getSingleHadith(String slug, int number) async {
    // If book is loaded or cached locally
    if (_inMemoryCache.containsKey(slug)) {
      try {
        return _inMemoryCache[slug]!.firstWhere((h) => h.number == number);
      } catch (_) {}
    }

    final file = await _getBookFile(slug);
    if (file.existsSync()) {
      final all = await loadBookHadiths(slug);
      try {
        return all.firstWhere((h) => h.number == number);
      } catch (_) {}
    }

    // Fallback: Fetch single hadith from online endpoint
    try {
      final url = 'https://hadis-api-id.vercel.app/hadith/$slug/$number';
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = json.decode(res.body) as Map<String, dynamic>;
        return HadithItem.fromJson(data, bookSlug: slug);
      }
    } catch (_) {}
    return null;
  }

  // Search hadiths across a book or loaded data
  List<HadithItem> searchInList(List<HadithItem> source, String query) {
    if (query.trim().isEmpty) return source;

    final q = query.trim().toLowerCase();
    final numberQuery = int.tryParse(q);

    return source.where((item) {
      if (numberQuery != null && item.number == numberQuery) {
        return true;
      }
      return item.id.toLowerCase().contains(q) || item.arab.contains(q);
    }).toList();
  }

  // Filter hadiths by keywords (e.g. topic tags)
  List<HadithItem> filterByKeywords(
    List<HadithItem> source,
    List<String> keywords,
  ) {
    if (keywords.isEmpty) return source;
    return source.where((item) {
      final text = item.id.toLowerCase();
      for (final kw in keywords) {
        if (text.contains(kw.toLowerCase())) return true;
      }
      return false;
    }).toList();
  }
}
