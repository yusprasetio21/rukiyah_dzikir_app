// lib/screens/hadith_reader_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';
import '../services/hadith_service.dart';
import '../services/preferences_service.dart';

class HadithReaderScreen extends StatefulWidget {
  final HadithBook book;
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;
  final int? initialHadithNumber;

  const HadithReaderScreen({
    super.key,
    required this.book,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
    this.initialHadithNumber,
  });

  @override
  State<HadithReaderScreen> createState() => _HadithReaderScreenState();
}

class _HadithReaderScreenState extends State<HadithReaderScreen> {
  late String _theme;
  late String _fontSize;
  bool _isLoading = true;
  bool _isDownloaded = false;
  bool _isDownloading = false;
  double _downloadProgress = 0.0;
  String _errorMessage = '';

  List<HadithItem> _allHadiths = [];
  List<HadithItem> _displayedHadiths = [];

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchActive = false;

  @override
  void initState() {
    super.initState();
    _theme = widget.themeStr;
    _fontSize = widget.fontSize;
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  ThemeColors get tc => ThemeColors(_theme);

  // Font size multiplier based on standard app scale
  double get _arabicFontSize {
    switch (_fontSize) {
      case 'S':
        return 24.0;
      case 'M':
        return 28.0;
      case 'L':
        return 32.0;
      case 'XL':
        return 38.0;
      case 'XXL':
        return 44.0;
      case 'XXXL':
        return 52.0;
      default:
        return 28.0;
    }
  }

  double get _translationFontSize {
    switch (_fontSize) {
      case 'S':
        return 12.5;
      case 'M':
        return 13.5;
      case 'L':
        return 14.5;
      case 'XL':
        return 16.0;
      case 'XXL':
        return 17.5;
      case 'XXXL':
        return 19.0;
      default:
        return 14.5;
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final downloaded =
        await HadithService.instance.isBookDownloaded(widget.book.slug);
    setState(() => _isDownloaded = downloaded);

    try {
      final items =
          await HadithService.instance.loadBookHadiths(widget.book.slug);
      if (mounted) {
        setState(() {
          _allHadiths = items;
          _displayedHadiths = items;
          _isLoading = false;
        });

        // If there's an initial number to jump to
        if (widget.initialHadithNumber != null && items.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _jumpToNumber(widget.initialHadithNumber!);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat hadits: $e';
        });
      }
    }
  }

  Future<void> _downloadCurrentBook() async {
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      await HadithService.instance.downloadBook(
        widget.book.slug,
        onProgress: (p) {
          if (mounted) {
            setState(() => _downloadProgress = p);
          }
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.book.name} berhasil diunduh offline!'),
            backgroundColor: AppColors.g,
            duration: const Duration(seconds: 2),
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunduh: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  void _onSearchChanged(String query) {
    if (query.trim().isEmpty) {
      setState(() => _displayedHadiths = _allHadiths);
      return;
    }
    final filtered = HadithService.instance.searchInList(_allHadiths, query);
    setState(() => _displayedHadiths = filtered);
  }

  void _jumpToNumber(int number) {
    final index = _displayedHadiths.indexWhere((h) => h.number == number);
    if (index != -1) {
      // Approximate scroll position
      _scrollController.animateTo(
        index * 240.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hadits No. $number tidak ditemukan di daftar ini.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showJumpDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: tc.bg1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Lompat ke Nomor Hadits',
            style: TextStyle(
              color: tc.tx1,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan nomor antara 1 - ${widget.book.total}:',
                style: TextStyle(color: tc.tx2, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                style: TextStyle(color: tc.tx1, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'Contoh: 1',
                  hintStyle: TextStyle(color: tc.tx3),
                  filled: true,
                  fillColor: tc.bg2,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: tc.primary, width: 2),
                  ),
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
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final text = controller.text.trim();
                final num = int.tryParse(text);
                if (num != null && num > 0) {
                  Navigator.pop(ctx);
                  _jumpToNumber(num);
                }
              },
              child: const Text('Buka'),
            ),
          ],
        );
      },
    );
  }

  void _copyHadith(HadithItem item, String mode) {
    String textToCopy = '';
    final ref = '${widget.book.name} No. ${item.number}';

    if (mode == 'arab') {
      textToCopy = '${item.arab}\n\n($ref)';
    } else if (mode == 'id') {
      textToCopy = '"${item.id}"\n\n($ref)';
    } else {
      textToCopy = '${item.arab}\n\n"${item.id}"\n\n($ref)';
    }

    Clipboard.setData(ClipboardData(text: textToCopy));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Hadits No. ${item.number} disalin ke clipboard!'),
        backgroundColor: AppColors.g,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: tc.bg1,
        body: Column(
          children: [
            _buildAppBar(),
            if (_isDownloading) _buildDownloadProgressBar(),
            if (!_isDownloaded && !_isDownloading) _buildOfflinePromptBanner(),
            if (_isSearchActive) _buildSearchField(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final topInset = MediaQuery.of(context).viewPadding.top;
    return Container(
      color: AppColors.g,
      padding: EdgeInsets.only(
        top: topInset + 8,
        bottom: 12,
        left: 12,
        right: 12,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.book.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${widget.book.nameArabic} • ${widget.book.total} Hadits',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              _isSearchActive ? Icons.search_off : Icons.search,
              color: Colors.white,
              size: 22,
            ),
            tooltip: 'Cari di Kitab ini',
            onPressed: () {
              setState(() {
                _isSearchActive = !_isSearchActive;
                if (!_isSearchActive) {
                  _searchController.clear();
                  _displayedHadiths = _allHadiths;
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.tag, color: Colors.white, size: 22),
            tooltip: 'Lompat ke Nomor',
            onPressed: _showJumpDialog,
          ),
          _buildFontSizeButton(),
        ],
      ),
    );
  }

  Widget _buildFontSizeButton() {
    return PopupMenuButton<String>(
      initialValue: _fontSize,
      onSelected: (size) {
        setState(() => _fontSize = size);
        widget.onFontChange(size);
      },
      icon: const Icon(Icons.format_size, color: Colors.white, size: 22),
      offset: const Offset(0, 44),
      color: tc.bg2,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                Icon(Icons.check_circle_rounded, color: tc.primary, size: 18),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSearchField() {
    return Container(
      color: tc.bg2,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: TextStyle(color: tc.tx1, fontSize: 13.5),
        decoration: InputDecoration(
          hintText: 'Cari nomor atau kata kunci (contoh: niat, ruqyah)...',
          hintStyle: TextStyle(color: tc.tx3, fontSize: 12.5),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          prefixIcon: Icon(Icons.search, color: tc.tx3, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.close, color: tc.tx3, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: tc.bg1,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: tc.bd, width: 0.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: tc.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildOfflinePromptBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: tc.primary.withOpacity(0.08),
        border: Border(bottom: BorderSide(color: tc.bd, width: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_download_outlined, color: tc.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kitab belum tersimpan offline',
                  style: TextStyle(
                    color: tc.tx1,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Unduh (${widget.book.sizeMb} MB) agar bisa dibaca tanpa kuota',
                  style: TextStyle(color: tc.tx2, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: tc.primaryBg,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _downloadCurrentBook,
            child: const Text('Unduh',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadProgressBar() {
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
                  'Mengunduh ${widget.book.name}...',
                  style: TextStyle(color: tc.tx1, fontSize: 12),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: _downloadProgress > 0 ? _downloadProgress : null,
                  backgroundColor: tc.bg3,
                  valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
                  minHeight: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${(_downloadProgress * 100).toInt()}%',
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

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(tc.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'Memuat hadits...',
              style: TextStyle(color: tc.tx2, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: Colors.red[400], size: 48),
              const SizedBox(height: 12),
              Text(
                _errorMessage,
                style: TextStyle(color: tc.tx2, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: tc.primaryBg),
                onPressed: _loadData,
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text('Coba Lagi',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    if (_displayedHadiths.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, color: tc.tx3, size: 48),
            const SizedBox(height: 12),
            Text(
              'Tidak ada hadits yang cocok.',
              style: TextStyle(color: tc.tx2, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      itemCount: _displayedHadiths.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final item = _displayedHadiths[index];
        return _buildHadithCard(item);
      },
    );
  }

  Widget _buildHadithCard(HadithItem item) {
    final isBookmarked = PreferencesService.instance
        .isHadithBookmarked(widget.book.slug, item.number);

    return Container(
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tc.bd, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: tc.bg2,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: tc.bd, width: 0.5)),
            ),
            child: Row(
              children: [
                // Number Medallion Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: tc.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: tc.primary.withOpacity(0.3), width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.format_quote, size: 14, color: tc.primary),
                      const SizedBox(width: 4),
                      Text(
                        'No. ${item.number}',
                        style: TextStyle(
                          color: tc.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.book.name,
                    style: TextStyle(
                      color: tc.tx2,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Bookmark Icon
                IconButton(
                  icon: Icon(
                    isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: isBookmarked ? tc.primary : tc.tx3,
                    size: 22,
                  ),
                  onPressed: () async {
                    await PreferencesService.instance
                        .toggleHadithBookmark(widget.book.slug, item.number);
                    HapticFeedback.selectionClick();
                    setState(() {});
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),

          // Card Content: Arabic & Indonesian (Rata Tengah / Centered)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Arabic text (Rata Kiri-Kanan / Justify)
                Text(
                  item.arab,
                  textAlign: TextAlign.justify,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: _arabicFontSize,
                    color: tc.tx1,
                    height: 2.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                // Elegant Centered Divider Ornament
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Container(
                        height: 0.8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              tc.bd.withOpacity(0.0),
                              tc.bd,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.stars_rounded,
                        size: 14,
                        color: tc.primary.withOpacity(0.6),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 0.8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              tc.bd,
                              tc.bd.withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Indonesian translation (Rata Tengah Layar)
                _buildFormattedTranslation(item.id),
              ],
            ),
          ),

          // Card Footer Toolbar (Rata Tengah)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: tc.bg2.withOpacity(0.5),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(13)),
              border: Border(top: BorderSide(color: tc.bd, width: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PopupMenuButton<String>(
                  onSelected: (mode) => _copyHadith(item, mode),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  color: tc.bg1,
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'all',
                      height: 38,
                      child: Text('Salin Arab & Terjemahan',
                          style: TextStyle(fontSize: 12.5, color: tc.tx1)),
                    ),
                    PopupMenuItem(
                      value: 'arab',
                      height: 38,
                      child: Text('Salin Arab Saja',
                          style: TextStyle(fontSize: 12.5, color: tc.tx1)),
                    ),
                    PopupMenuItem(
                      value: 'id',
                      height: 38,
                      child: Text('Salin Terjemahan Saja',
                          style: TextStyle(fontSize: 12.5, color: tc.tx1)),
                    ),
                  ],
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: tc.bg1,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tc.bd, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 14, color: tc.tx2),
                        const SizedBox(width: 6),
                        Text(
                          'Salin Hadits',
                          style: TextStyle(
                            fontSize: 12,
                            color: tc.tx2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Format translation so [sanad/perawi] in brackets looks stylish (Rata Tengah)
  Widget _buildFormattedTranslation(String raw) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'\[(.*?)\]');
    int lastEnd = 0;

    for (final match in regex.allMatches(raw)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: raw.substring(lastEnd, match.start),
          style: TextStyle(
            fontSize: _translationFontSize,
            color: tc.tx2,
            height: 1.65,
          ),
        ));
      }

      final inner = match.group(1) ?? '';
      spans.add(TextSpan(
        text: '[$inner]',
        style: TextStyle(
          fontSize: _translationFontSize,
          color: tc.primary,
          fontWeight: FontWeight.w600,
          height: 1.65,
        ),
      ));

      lastEnd = match.end;
    }

    if (lastEnd < raw.length) {
      spans.add(TextSpan(
        text: raw.substring(lastEnd),
        style: TextStyle(
          fontSize: _translationFontSize,
          color: tc.tx2,
          height: 1.65,
        ),
      ));
    }

    return RichText(
      textAlign: TextAlign.justify,
      text: TextSpan(children: spans),
    );
  }
}
