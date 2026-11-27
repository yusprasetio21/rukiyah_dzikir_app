// lib/screens/hadith_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';
import '../services/hadith_service.dart';
import '../services/preferences_service.dart';
import '../widgets/common_topbar.dart';
import 'hadith_reader_screen.dart';

class HadithScreen extends StatefulWidget {
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;

  const HadithScreen({
    super.key,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
  });

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen>
    with SingleTickerProviderStateMixin {
  late String _theme;
  late String _fontSize;
  late TabController _tabController;

  // Download state
  final Map<String, bool> _downloadedMap = {};
  final Map<String, double> _downloadProgressMap = {};
  bool _isDownloadingAll = false;
  double _overallDownloadProgress = 0.0;
  String _currentDownloadingBookName = '';

  // Search & Filter
  final TextEditingController _searchController = TextEditingController();
  int _selectedTopicIndex = 0;
  bool _isSearching = false;
  List<HadithSearchResult> _searchResults = [];
  bool _isSearchingData = false;

  @override
  void initState() {
    super.initState();
    _theme = widget.themeStr;
    _fontSize = widget.fontSize;
    _tabController = TabController(length: 2, vsync: this);
    _checkDownloadedStatus();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  ThemeColors get tc => ThemeColors(_theme);

  Future<void> _checkDownloadedStatus() async {
    for (final b in HadithService.books) {
      final exists = await HadithService.instance.isBookDownloaded(b.slug);
      _downloadedMap[b.slug] = exists;
    }
    if (mounted) setState(() {});
  }

  Future<void> _downloadSingleBook(HadithBook book) async {
    setState(() {
      _downloadProgressMap[book.slug] = 0.01;
    });

    try {
      await HadithService.instance.downloadBook(
        book.slug,
        onProgress: (p) {
          if (mounted) {
            setState(() {
              _downloadProgressMap[book.slug] = p;
            });
          }
        },
      );

      _downloadedMap[book.slug] = true;
      _downloadProgressMap.remove(book.slug);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${book.name} berhasil disimpan offline!'),
            backgroundColor: AppColors.g,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      _downloadProgressMap.remove(book.slug);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunduh ${book.name}: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } finally {
      if (mounted) setState(() {});
    }
  }

  Future<void> _downloadAll() async {
    setState(() {
      _isDownloadingAll = true;
      _overallDownloadProgress = 0.0;
    });

    try {
      await HadithService.instance.downloadAllBooks(
        onProgress: (idx, total, bookName, bookProg, overall) {
          if (mounted) {
            setState(() {
              _currentDownloadingBookName = bookName;
              _overallDownloadProgress = overall;
              final b = HadithService.books[idx];
              _downloadProgressMap[b.slug] = bookProg;
            });
          }
        },
      );

      await _checkDownloadedStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Alhamdulillah! Semua 9 Kitab berhasil diunduh offline.'),
            backgroundColor: AppColors.g,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kendala saat mengunduh: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloadingAll = false;
          _downloadProgressMap.clear();
        });
      }
    }
  }

  void _showStorageManagerSheet() async {
    final bytes = await HadithService.instance.getTotalDownloadedSizeBytes();
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
    final count = await HadithService.instance.getDownloadedBooksCount();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: tc.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.storage_rounded,
                            color: tc.primary, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pengelola Memori Hadits',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: tc.tx1,
                              ),
                            ),
                            Text(
                              '$count dari 9 Kitab Tersimpan ($mb MB)',
                              style: TextStyle(fontSize: 12.5, color: tc.tx2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Divider(color: tc.bd, height: 1),
                  const SizedBox(height: 16),
                  if (count < 9)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tc.primaryBg,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        _isDownloadingAll
                            ? 'Sedang Mengunduh (${(_overallDownloadProgress * 100).toInt()}%)'
                            : 'Unduh Semua Kitab (Kutubut Tis\'ah)',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onPressed: _isDownloadingAll
                          ? null
                          : () {
                              Navigator.pop(ctx);
                              _downloadAll();
                            },
                    ),
                  if (count > 0) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[600],
                        side: BorderSide(color: Colors.red.withOpacity(0.4)),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.delete_sweep_rounded),
                      label: const Text('Hapus Semua Data Offline'),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            backgroundColor: tc.bg1,
                            title: Text('Hapus Data Hadits?',
                                style: TextStyle(color: tc.tx1)),
                            content: Text(
                              'Data offline hadits ($mb MB) akan dihapus untuk mengosongkan memori HP. Anda tetap bisa mengunduhnya lagi nanti.',
                              style: TextStyle(color: tc.tx2, fontSize: 13),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: Text('Batal',
                                    style: TextStyle(color: tc.tx3)),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red[700]),
                                onPressed: () => Navigator.pop(c, true),
                                child: const Text('Hapus',
                                    style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          await HadithService.instance.deleteAllBooks();
                          await _checkDownloadedStatus();
                          if (ctx.mounted) Navigator.pop(ctx);
                          final scaffold = ScaffoldMessenger.maybeOf(context);
                          scaffold?.showSnackBar(
                            const SnackBar(
                              content: Text('Semua cache hadits telah dihapus.'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Trigger search or topic filter
  Future<void> _performSearch(String query, {List<String>? keywords}) async {
    final q = query.trim();
    if (q.isEmpty && (keywords == null || keywords.isEmpty)) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _isSearchingData = true;
    });

    final results = <HadithSearchResult>[];

    // Search across downloaded books or popular ones (Bukhari & Muslim first)
    for (final book in HadithService.books) {
      final isDownloaded = _downloadedMap[book.slug] ?? false;
      // We search books that are either downloaded or load them
      if (isDownloaded) {
        final hadiths =
            await HadithService.instance.loadBookHadiths(book.slug);
        List<HadithItem> matched;
        if (keywords != null && keywords.isNotEmpty) {
          matched = HadithService.instance.filterByKeywords(hadiths, keywords);
        } else {
          matched = HadithService.instance.searchInList(hadiths, q);
        }

        for (final item in matched.take(30)) {
          results.add(HadithSearchResult(book: book, item: item));
        }
      }
      if (results.length >= 60) break;
    }

    // If no downloaded books yet, search online from Bukhari
    if (results.isEmpty) {
      try {
        final bukhariHadiths =
            await HadithService.instance.loadBookHadiths('bukhari');
        final bukhari = HadithService.books.first;
        List<HadithItem> matched;
        if (keywords != null && keywords.isNotEmpty) {
          matched =
              HadithService.instance.filterByKeywords(bukhariHadiths, keywords);
        } else {
          matched = HadithService.instance.searchInList(bukhariHadiths, q);
        }
        for (final item in matched.take(20)) {
          results.add(HadithSearchResult(book: bukhari, item: item));
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _searchResults = results;
        _isSearchingData = false;
      });
    }
  }

  void _openReader(HadithBook book, {int? jumpToNumber}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HadithReaderScreen(
          book: book,
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: (t) {
            setState(() => _theme = t);
            widget.onThemeChange(t);
          },
          onFontChange: (f) {
            setState(() => _fontSize = f);
            widget.onFontChange(f);
          },
          initialHadithNumber: jumpToNumber,
        ),
      ),
    ).then((_) {
      _checkDownloadedStatus();
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Common Top Bar with Theme and Font controls
        CommonTopBar(
          title: 'Hadits Nabawi',
          subtitle: 'Kutubut Tis\'ah • 38.000+ Hadits',
          themeStr: _theme,
          fontSize: _fontSize,
          onThemeChange: (t) {
            setState(() => _theme = t);
            widget.onThemeChange(t);
          },
          onFontChange: (f) {
            setState(() => _fontSize = f);
            widget.onFontChange(f);
          },
          extra: IconButton(
            icon: const Icon(Icons.cloud_download_outlined,
                color: Colors.white, size: 22),
            tooltip: 'Pengelola Memori Hadits',
            onPressed: _showStorageManagerSheet,
          ),
        ),

        // Download all progress bar
        if (_isDownloadingAll) _buildGlobalDownloadProgressBar(),

        // Search Bar & Topic Filter Chips
        _buildSearchAndFilterSection(),

        // Tab Selector (9 Kitab / Tersimpan)
        if (!_isSearching) _buildTabBar(),

        // Content Area
        Expanded(
          child: _isSearching
              ? _buildSearchResults()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBooksList(),
                    _buildBookmarksList(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildGlobalDownloadProgressBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: tc.bg2,
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mengunduh $_currentDownloadingBookName...',
                  style: TextStyle(
                    color: tc.tx1,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: _overallDownloadProgress,
                  backgroundColor: tc.bg3,
                  valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
                  minHeight: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${(_overallDownloadProgress * 100).toInt()}%',
            style: TextStyle(
              color: tc.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterSection() {
    return Container(
      color: tc.bg1,
      padding: const EdgeInsets.only(left: 14, right: 14, top: 10, bottom: 6),
      child: Column(
        children: [
          // Search TextField
          TextField(
            controller: _searchController,
            onSubmitted: (val) => _performSearch(val),
            style: TextStyle(color: tc.tx1, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Cari hadits (contoh: niat, ruqyah, 1)...',
              hintStyle: TextStyle(color: tc.tx3, fontSize: 12.5),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              prefixIcon: Icon(Icons.search, color: tc.tx3, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close, color: tc.tx3, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedTopicIndex = 0;
                          _isSearching = false;
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: tc.bg2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tc.bd, width: 0.8),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tc.primary, width: 1.5),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Topic Filter Chips
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: HadithService.quickTopics.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final topic = HadithService.quickTopics[index];
                final isSelected = _selectedTopicIndex == index;

                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedTopicIndex = index);
                    if (index == 0) {
                      setState(() => _isSearching = false);
                    } else {
                      _performSearch('', keywords: topic.keywords);
                    }
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? tc.primaryBg
                          : tc.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? tc.primaryBg
                            : tc.bd,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          topic.icon,
                          size: 14,
                          color: isSelected ? Colors.white : tc.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          topic.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? Colors.white : tc.tx1,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: tc.bg1,
        border: Border(bottom: BorderSide(color: tc.bd, width: 0.8)),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: tc.primary,
        unselectedLabelColor: tc.tx3,
        indicatorColor: tc.primary,
        indicatorWeight: 2.5,
        tabs: const [
          Tab(text: 'Daftar 9 Kitab'),
          Tab(text: 'Tersimpan / Favorit'),
        ],
      ),
    );
  }

  Widget _buildBooksList() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: HadithService.books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final book = HadithService.books[index];
        final isDownloaded = _downloadedMap[book.slug] ?? false;
        final downloadProgress = _downloadProgressMap[book.slug];

        return Container(
          decoration: BoxDecoration(
            color: tc.bg1,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tc.bd, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openReader(book),
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Row(
                  children: [
                    // Book Icon Badge
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: tc.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: tc.primary.withOpacity(0.2), width: 0.8),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: tc.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Book Title & Arabic Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.name,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: tc.tx1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${book.nameArabic} • ${book.total} Hadits',
                            style: TextStyle(
                              fontSize: 12,
                              color: tc.tx2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Download status / action button
                    if (downloadProgress != null)
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: downloadProgress > 0 ? downloadProgress : null,
                              strokeWidth: 3,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(tc.primary),
                            ),
                            Text(
                              '${(downloadProgress * 100).toInt()}%',
                              style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: tc.primary),
                            ),
                          ],
                        ),
                      )
                    else if (isDownloaded)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.green.withOpacity(0.3), width: 0.8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: Colors.green),
                            SizedBox(width: 4),
                            Text(
                              'Offline',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      IconButton(
                        icon: Icon(Icons.download_for_offline_outlined,
                            color: tc.primary, size: 24),
                        tooltip: 'Unduh (${book.sizeMb} MB)',
                        onPressed: () => _downloadSingleBook(book),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookmarksList() {
    final bookmarks = PreferencesService.instance.hadithBookmarks;

    if (bookmarks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bookmark_border_rounded, size: 54, color: tc.tx3),
              const SizedBox(height: 12),
              Text(
                'Belum Ada Hadits Tersimpan',
                style: TextStyle(
                  color: tc.tx1,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tandai hadits favorit dengan menekan ikon bookmark saat membaca.',
                textAlign: TextAlign.center,
                style: TextStyle(color: tc.tx3, fontSize: 12.5),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: bookmarks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final key = bookmarks[index];
        final parts = key.split(':');
        final slug = parts[0];
        final number = int.tryParse(parts[1]) ?? 1;
        final book = HadithService.instance.getBook(slug);

        return FutureBuilder<HadithItem?>(
          future: HadithService.instance.getSingleHadith(slug, number),
          builder: (context, snapshot) {
            final item = snapshot.data;

            return Container(
              decoration: BoxDecoration(
                color: tc.bg1,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tc.bd, width: 0.8),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tc.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.bookmark_rounded,
                      color: tc.primary, size: 20),
                ),
                title: Text(
                  '${book?.name ?? slug} No. $number',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: tc.tx1,
                  ),
                ),
                subtitle: item != null
                    ? Text(
                        item.id,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: tc.tx2),
                      )
                    : Text(
                        'Memuat teks hadits...',
                        style: TextStyle(fontSize: 11, color: tc.tx3),
                      ),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () {
                  if (book != null) {
                    _openReader(book, jumpToNumber: number);
                  }
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchResults() {
    if (_isSearchingData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
            ),
            const SizedBox(height: 14),
            Text(
              'Mencari hadits...',
              style: TextStyle(color: tc.tx2, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, size: 50, color: tc.tx3),
              const SizedBox(height: 12),
              Text(
                'Tidak ada hadits yang cocok.',
                style: TextStyle(
                    color: tc.tx1, fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                'Coba kata kunci lain atau unduh lebih banyak kitab untuk pencarian offline lengkap.',
                textAlign: TextAlign.center,
                style: TextStyle(color: tc.tx3, fontSize: 12.5),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: _searchResults.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final res = _searchResults[index];
        return Container(
          decoration: BoxDecoration(
            color: tc.bg1,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tc.bd, width: 0.8),
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            title: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tc.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${res.book.name} No. ${res.item.number}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tc.primary,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(
                res.item.id,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: tc.tx2, height: 1.4),
              ),
            ),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _openReader(res.book, jumpToNumber: res.item.number),
          ),
        );
      },
    );
  }
}

class HadithSearchResult {
  final HadithBook book;
  final HadithItem item;

  const HadithSearchResult({required this.book, required this.item});
}
