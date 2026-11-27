// lib/screens/doa_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';
import '../data/doa_data.dart';
import '../widgets/common_topbar.dart';

class DoaScreen extends StatefulWidget {
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;

  const DoaScreen({
    super.key,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
  });

  @override
  State<DoaScreen> createState() => _DoaScreenState();
}

class _DoaScreenState extends State<DoaScreen> {
  late String _theme;
  late String _fontSize;
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _theme = widget.themeStr;
    _fontSize = widget.fontSize;
    _searchController.addListener(() {
      final q = _searchController.text.trim().toLowerCase();
      if (q != _searchQuery) {
        setState(() => _searchQuery = q);
      }
    });
  }

  @override
  void didUpdateWidget(covariant DoaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeStr != widget.themeStr) {
      _theme = widget.themeStr;
    }
    if (oldWidget.fontSize != widget.fontSize) {
      _fontSize = widget.fontSize;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ThemeColors get tc => ThemeColors(_theme);

  static double _arFontSize(String s) =>
      const {'S': 24.0, 'M': 28.0, 'L': 32.0, 'XL': 38.0, 'XXL': 44.0, 'XXXL': 52.0}[s] ?? 28.0;

  static double _trFontSize(String s) =>
      const {'S': 13.0, 'M': 15.0, 'L': 17.0, 'XL': 20.0, 'XXL': 24.0, 'XXXL': 28.0}[s] ?? 15.0;

  static double _latFontSize(String s) =>
      const {'S': 12.0, 'M': 14.0, 'L': 16.0, 'XL': 19.0, 'XXL': 22.0, 'XXXL': 25.0}[s] ?? 14.0;

  List<DoaItem> get _filteredList {
    return kDoaList.where((doa) {
      final matchCategory =
          _selectedCategory == 'Semua' || doa.category == _selectedCategory;
      if (!matchCategory) return false;

      if (_searchQuery.isEmpty) return true;

      final title = doa.title.toLowerCase();
      final latin = doa.latin.toLowerCase();
      final translation = doa.translation.toLowerCase();
      final source = doa.source.toLowerCase();

      return title.contains(_searchQuery) ||
          latin.contains(_searchQuery) ||
          translation.contains(_searchQuery) ||
          source.contains(_searchQuery);
    }).toList();
  }

  void _copyDoa(DoaItem doa) {
    final text = '''${doa.title}
(${doa.source})

${doa.arabic}

Latin:
${doa.latin}

Artinya:
"${doa.translation}"''';

    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${doa.title} berhasil disalin ke clipboard',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: tc.primaryBg,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredList;
    final arSize = _arFontSize(_fontSize);
    final trSize = _trFontSize(_fontSize);
    final latSize = _latFontSize(_fontSize);

    return Scaffold(
      backgroundColor: tc.bg3,
      body: Column(
        children: [
          CommonTopBar(
            title: 'Kumpulan Doa',
            subtitle: '${kDoaList.length} Doa Harian & Pilihan',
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
          ),

          // Search Box & Category Filters
          _buildFilterHeader(),

          // Doa List Vertical
          Expanded(
            child: list.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final doa = list[index];
                      return _buildDoaCard(
                        doa: doa,
                        index: index + 1,
                        arSize: arSize,
                        trSize: trSize,
                        latSize: latSize,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      color: tc.bg1,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search TextField
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: tc.bg2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tc.bd),
            ),
            child: TextField(
              controller: _searchController,
              style: TextStyle(fontSize: 13, color: tc.tx1),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                prefixIcon: Icon(Icons.search, size: 20, color: tc.tx3),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, size: 18, color: tc.tx3),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                hintText: 'Cari doa harian, latin, atau artinya...',
                hintStyle: TextStyle(fontSize: 13, color: tc.tx3),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: kDoaCategories.map((category) {
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = category);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? tc.primaryBg : tc.bg2,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? tc.primaryBg : tc.bd,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        category,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected ? Colors.white : tc.tx2,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoaCard({
    required DoaItem doa,
    required int index,
    required double arSize,
    required double trSize,
    required double latSize,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tc.bd.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _theme == 'dark' ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Nomor, Judul & Tombol Copy
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: tc.bg2.withValues(alpha: 0.6),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: tc.bd, width: 0.8)),
            ),
            child: Row(
              children: [
                // Nomor Doa
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tc.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${doa.id}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tc.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Judul Doa & Kategori
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doa.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: tc.tx1,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: tc.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          doa.category,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: tc.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Tombol Salin Doa
                IconButton(
                  tooltip: 'Salin Doa',
                  icon: Icon(Icons.copy_rounded, size: 18, color: tc.tx3),
                  onPressed: () => _copyDoa(doa),
                ),
              ],
            ),
          ),

          // Body Content: Arab, Latin, Terjemahan
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Teks Arab
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    doa.arabic,
                    style: TextStyle(
                      fontFamily: 'ScheherazadeNew',
                      fontSize: arSize * 0.88,
                      fontWeight: FontWeight.w700,
                      color: tc.arabicColor,
                      height: 2.1,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(height: 14),

                // Divider tipis
                Divider(color: tc.bd.withValues(alpha: 0.7), height: 1),
                const SizedBox(height: 12),

                // 2. Teks Latin
                Text(
                  doa.latin,
                  style: TextStyle(
                    fontSize: latSize * 0.9,
                    color: tc.tx2,
                    fontStyle: FontStyle.italic,
                    height: 1.6,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 10),

                // 3. Terjemahan / Arti Bahasa Indonesia
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tc.bg2.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tc.bd.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.translate_rounded,
                            size: 14,
                            color: tc.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Artinya:',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: tc.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        doa.translation,
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                          fontSize: trSize * 0.9,
                          color: tc.tx1,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. Riwayat / Sumber
                if (doa.source.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.menu_book_outlined,
                          size: 13,
                          color: tc.tx3,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          doa.source,
                          textAlign: TextAlign.left,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: tc.tx3,
                            fontStyle: FontStyle.italic,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: tc.bg2,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 48,
                color: tc.tx3,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Doa Tidak Ditemukan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: tc.tx1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tidak ada doa yang cocok dengan kata kunci "${_searchController.text}"',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: tc.tx2,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                _searchController.clear();
                setState(() => _selectedCategory = 'Semua');
              },
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reset Pencarian'),
              style: ElevatedButton.styleFrom(
                backgroundColor: tc.primaryBg,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
