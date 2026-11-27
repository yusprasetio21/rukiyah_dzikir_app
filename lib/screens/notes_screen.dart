// lib/screens/notes_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../app_theme.dart';
import '../services/preferences_service.dart';

// ─── Model ────────────────────────────────────────────────────────────────────

class NoteModel {
  final String id;
  String title;
  List<dynamic> delta;
  String date;
  List<String> labels;
  bool pinned;

  NoteModel({
    required this.id,
    required this.title,
    required this.delta,
    required this.date,
    this.labels = const [],
    this.pinned = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'delta': delta,
        'date': date,
        'labels': labels,
        'pinned': pinned,
      };

  factory NoteModel.fromJson(Map<String, dynamic> j) {
    List<dynamic> delta;
    if (j['delta'] != null) {
      delta = j['delta'] as List<dynamic>;
    } else {
      final content = j['content'] as String? ?? '';
      delta = [
        {'insert': content.isEmpty ? '\n' : '$content\n'}
      ];
    }
    return NoteModel(
      id: j['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: j['title'] as String? ?? '',
      delta: delta,
      date: j['date'] as String? ?? '',
      labels: (j['labels'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
      pinned: j['pinned'] as bool? ?? false,
    );
  }
}

// Sandbox dynamic path translation to keep images working across app launches
Future<List<dynamic>> _sanitizeSandboxPaths(List<dynamic> delta) async {
  final appDir = await getApplicationDocumentsDirectory();
  String jsonStr = json.encode(delta);
  final winPath = appDir.path.replaceAll('\\', '\\\\');
  final unixPath = appDir.path.replaceAll('\\', '/');
  jsonStr = jsonStr.replaceAll(winPath, '[APP_DOCS]');
  jsonStr = jsonStr.replaceAll(unixPath, '[APP_DOCS]');
  return json.decode(jsonStr) as List<dynamic>;
}

Future<List<dynamic>> _restoreSandboxPaths(List<dynamic> delta) async {
  final appDir = await getApplicationDocumentsDirectory();
  final targetPath = appDir.path.replaceAll('\\', '/');
  String jsonStr = json.encode(delta);
  jsonStr = jsonStr.replaceAll('[APP_DOCS]', targetPath);
  return json.decode(jsonStr) as List<dynamic>;
}

// ─── Formatter Delta ke Teks Rapi (WhatsApp / Notepad) ───────────────────────────

class _DeltaLine {
  final List<_DeltaSpan> spans = [];
  Map<String, dynamic> blockAttributes = {};
}

class _DeltaSpan {
  final String text;
  final Map<String, dynamic> attributes;
  final bool isImage;
  _DeltaSpan(this.text, [this.attributes = const {}, this.isImage = false]);
}

List<_DeltaLine> _parseDeltaLines(List<dynamic> delta) {
  final lines = <_DeltaLine>[];
  var currentLine = _DeltaLine();

  for (final op in delta) {
    if (op is! Map) continue;
    final insert = op['insert'];
    final attributes = (op['attributes'] is Map)
        ? Map<String, dynamic>.from(op['attributes'] as Map)
        : <String, dynamic>{};

    if (insert is Map) {
      if (insert.containsKey('image')) {
        currentLine.spans.add(_DeltaSpan('[Gambar]', attributes, true));
      }
      continue;
    }

    if (insert is! String) continue;

    final str = insert;
    final parts = str.split('\n');
    for (int i = 0; i < parts.length; i++) {
      final part = parts[i];
      if (part.isNotEmpty) {
        currentLine.spans.add(_DeltaSpan(part, attributes));
      }
      if (i < parts.length - 1) {
        currentLine.blockAttributes = attributes;
        lines.add(currentLine);
        currentLine = _DeltaLine();
      }
    }
  }

  if (currentLine.spans.isNotEmpty) {
    lines.add(currentLine);
  }

  return lines;
}

String _formatSpan(_DeltaSpan span) {
  if (span.isImage) return '';
  var t = span.text;
  if (t.isEmpty) return '';

  final attrs = span.attributes;
  final isBold = attrs['bold'] == true;
  final isItalic = attrs['italic'] == true;
  final isStrike = attrs['strike'] == true;
  final isCode = attrs['code'] == true;
  final link = attrs['link'];

  if (!isBold && !isItalic && !isStrike && !isCode && link == null) {
    return t;
  }

  if (t.trim().isEmpty) return t;

  final trimmed = t.trim();
  final leading = t.substring(0, t.indexOf(trimmed));
  final trailing = t.substring(t.indexOf(trimmed) + trimmed.length);

  String core = trimmed;
  if (isCode) {
    core = '`$core`';
  } else {
    if (isStrike) core = '~$core~';
    if (isItalic) core = '_${core}_';
    if (isBold) core = '*$core*';
  }

  if (link is String && link.isNotEmpty && link != core) {
    core = '$core ($link)';
  }

  return '$leading$core$trailing';
}

/// Mengubah Quill Delta menjadi teks terformat rapi sesuai gaya markdown
/// WhatsApp dan Notepad (bullet list `- `, numbered list `1. `, checklist `☐ / ☑ `,
/// bold `*text*`, italic `_text_`, quote `> `, code block ```).
String quillDeltaToFormattedText(List<dynamic> delta, {String? title}) {
  final lines = _parseDeltaLines(delta);
  final buffer = StringBuffer();

  final cleanTitle = title?.trim() ?? '';
  if (cleanTitle.isNotEmpty && cleanTitle != 'Untitled') {
    buffer.writeln('*$cleanTitle*');
    buffer.writeln();
  }

  int orderedListCounter = 1;
  bool inCodeBlock = false;

  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    final attrs = line.blockAttributes;
    final isCodeBlock = attrs['code-block'] == true;
    final listType = attrs['list'];
    final isBlockquote = attrs['blockquote'] == true;
    final header = attrs['header'];
    final indent = (attrs['indent'] as int? ?? 0).clamp(0, 8);
    final indentSpaces = '  ' * indent;

    // Handle code block wrapping
    if (isCodeBlock && !inCodeBlock) {
      buffer.writeln('```');
      inCodeBlock = true;
    } else if (!isCodeBlock && inCodeBlock) {
      buffer.writeln('```');
      inCodeBlock = false;
    }

    if (listType == 'ordered') {
      // lanjut nomor
    } else {
      orderedListCounter = 1;
    }

    final rawLineText = line.spans.map(_formatSpan).join();

    // Jika baris kosong tanpa atribut blok
    if (line.spans.isEmpty && attrs.isEmpty) {
      buffer.writeln();
      continue;
    }

    if (isCodeBlock) {
      buffer.writeln(rawLineText);
    } else if (isBlockquote) {
      buffer.writeln('$indentSpaces> $rawLineText');
    } else if (header != null) {
      // Judul / Heading: dibuat bold
      buffer.writeln('$indentSpaces*${rawLineText.replaceAll('*', '')}*');
    } else if (listType == 'bullet') {
      buffer.writeln('$indentSpaces- $rawLineText');
    } else if (listType == 'ordered') {
      buffer.writeln('$indentSpaces$orderedListCounter. $rawLineText');
      orderedListCounter++;
    } else if (listType == 'checked') {
      buffer.writeln('$indentSpaces☑ $rawLineText');
    } else if (listType == 'unchecked') {
      buffer.writeln('$indentSpaces☐ $rawLineText');
    } else {
      buffer.writeln('$indentSpaces$rawLineText');
    }
  }

  if (inCodeBlock) {
    buffer.writeln('```');
  }

  return buffer.toString().trimRight();
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class NotesScreen extends StatefulWidget {
  final String themeStr;
  final void Function(String) onThemeChange;

  const NotesScreen({
    super.key,
    required this.themeStr,
    required this.onThemeChange,
  });

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<NoteModel> _notes = [];
  bool _isEditing = false;
  NoteModel? _editingNote;

  bool _isSearching = false;
  String _searchQuery = '';
  String? _filterLabel;
  String _sortMode = 'date';
  String? _localDirPath;

  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _initLocalDir();
  }

  Future<void> _initLocalDir() async {
    final dir = await getApplicationDocumentsDirectory();
    if (mounted) {
      setState(() {
        _localDirPath = dir.path;
      });
    }
  }

  File _resolveImageFile(String pathOrFilename) {
    if (_localDirPath == null) return File('');
    if (p.isAbsolute(pathOrFilename)) {
      final name = p.basename(pathOrFilename);
      return File('${_localDirPath!}/note_images/$name');
    }
    return File('${_localDirPath!}/note_images/$pathOrFilename');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadNotes() {
    final raw = PreferencesService.instance.notesRaw;
    try {
      final decoded = json.decode(raw) as List;
      setState(() {
        _notes = decoded
            .map((e) => NoteModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });
    } catch (_) {
      setState(() => _notes = []);
    }
  }

  void _saveNotes() {
    PreferencesService.instance
        .saveNotesRaw(json.encode(_notes.map((n) => n.toJson()).toList()));
  }

  Set<String> get _allLabels {
    final s = <String>{};
    for (final n in _notes) s.addAll(n.labels);
    return s;
  }

  List<NoteModel> get _filteredNotes {
    var list = [..._notes];
    if (_filterLabel != null) {
      list = list.where((n) => n.labels.contains(_filterLabel)).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((n) {
        String contentText = '';
        try {
          final doc = Document.fromJson(n.delta);
          contentText = doc.toPlainText();
        } catch (_) {}
        return n.title.toLowerCase().contains(q) || contentText.toLowerCase().contains(q);
      }).toList();
    }
    switch (_sortMode) {
      case 'az':
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'pinned':
        list.sort((a, b) => b.pinned ? 1 : -1);
        break;
      default:
        list.sort((a, b) {
          if (a.pinned && !b.pinned) return -1;
          if (!a.pinned && b.pinned) return 1;
          return b.date.compareTo(a.date);
        });
    }
    return list;
  }

  void _openNewNote() {
    final note = NoteModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: '',
      delta: [
        {'insert': '\n'}
      ],
      date: DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now()),
      labels: _filterLabel != null ? [_filterLabel!] : [],
    );
    setState(() {
      _editingNote = note;
      _isEditing = true;
    });
  }

  void _openNote(NoteModel note) {
    setState(() {
      _editingNote = note;
      _isEditing = true;
    });
  }

  void _saveNote(NoteModel updated) {
    setState(() {
      final idx = _notes.indexWhere((n) => n.id == updated.id);
      if (idx >= 0) {
        _notes[idx] = updated;
      } else {
        _notes.insert(0, updated);
      }
      _saveNotes();
      _isEditing = false;
      _editingNote = null;
    });
  }

  void _closeEditor() {
    setState(() {
      _isEditing = false;
      _editingNote = null;
    });
  }

  Future<void> _deleteNote(NoteModel note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tc.bg1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Note',
            style: TextStyle(
                color: tc.tx1, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
        content: Text(
          'Delete "${note.title.isEmpty ? 'Untitled' : note.title}"? Cannot be undone.',
          style: TextStyle(color: tc.tx2, fontSize: 13, fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: tc.tx3, fontFamily: 'Poppins')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red, fontFamily: 'Poppins')),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      HapticFeedback.mediumImpact();
      setState(() {
        _notes.removeWhere((n) => n.id == note.id);
        _saveNotes();
      });
    }
  }

  void _copyNoteCard(NoteModel note) {
    final formatted = quillDeltaToFormattedText(note.delta, title: note.title);
    Clipboard.setData(ClipboardData(text: formatted));
    HapticFeedback.lightImpact();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Catatan "${note.title.isEmpty ? 'Untitled' : note.title}" disalin dengan format rapi (siap kirim ke WA)',
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 12.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1B5E20),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _togglePin(NoteModel note) {
    setState(() {
      note.pinned = !note.pinned;
      _saveNotes();
    });
  }

  ThemeColors get tc => ThemeColors(widget.themeStr);

  @override
  Widget build(BuildContext context) {
    if (_isEditing && _editingNote != null) {
      return _NoteEditor(
        key: ValueKey(_editingNote!.id),
        note: _editingNote!,
        themeStr: widget.themeStr,
        onSave: _saveNote,
        onDiscard: _closeEditor,
        onDelete: () {
          _closeEditor();
          _notes.removeWhere((n) => n.id == _editingNote!.id);
          _saveNotes();
        },
      );
    }
    return _buildListView();
  }

  Widget _buildListView() {
    final filtered = _filteredNotes;
    final labels = _allLabels;

    return Scaffold(
      backgroundColor: tc.bg3,
      body: Column(
        children: [
          Container(
            color: AppColors.g,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                    child: Row(
                      children: [
                        if (_isSearching) ...[
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              autofocus: true,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 15, fontFamily: 'Poppins'),
                              decoration: InputDecoration(
                                hintText: 'Search notes...',
                                hintStyle: TextStyle(
                                    color: Colors.white.withOpacity(0.5), fontFamily: 'Poppins'),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: Colors.white70, size: 22),
                            onPressed: () => setState(() {
                              _isSearching = false;
                              _searchQuery = '';
                              _searchController.clear();
                            }),
                          ),
                        ] else ...[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('My Notes',
                                    style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        fontFamily: 'Poppins',
                                        letterSpacing: 0.5)),
                                Text(
                                  '${_notes.length} note${_notes.length == 1 ? '' : 's'}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontFamily: 'Poppins',
                                      color: Colors.white.withOpacity(0.75)),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.search,
                                color: Colors.white70, size: 22),
                            onPressed: () =>
                                setState(() => _isSearching = true),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.sort,
                                color: Colors.white70, size: 22),
                            offset: const Offset(0, 44),
                            color: tc.bg1,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            onSelected: (v) =>
                                setState(() => _sortMode = v),
                            itemBuilder: (_) => [
                              _sortItem('date', 'Newest first',
                                  Icons.access_time),
                              _sortItem(
                                  'az', 'A → Z', Icons.sort_by_alpha),
                              _sortItem('pinned', 'Pinned first',
                                  Icons.push_pin),
                            ],
                          ),
                          _buildThemeButton(),
                        ],
                      ],
                    ),
                  ),
                  if (labels.isNotEmpty)
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                        children: [
                          _labelChip(null, 'All'),
                          ...labels.map((l) => _labelChip(l, l)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                filtered.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                        physics: const BouncingScrollPhysics(),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) => _buildNoteCard(filtered[i]),
                      ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: FloatingActionButton(
                    onPressed: _openNewNote,
                    backgroundColor: tc.primaryBg,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 4,
                    child: const Icon(Icons.add,
                        color: Colors.white, size: 24),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _sortItem(
      String val, String label, IconData icon) {
    final active = _sortMode == val;
    return PopupMenuItem(
      value: val,
      child: Row(children: [
        Icon(icon, size: 16, color: active ? tc.primary : tc.tx3),
        const SizedBox(width: 10),
        Text(label,
            style: TextStyle(
                color: active ? tc.primary : tc.tx1,
                fontWeight:
                    active ? FontWeight.bold : FontWeight.normal,
                fontFamily: 'Poppins',
                fontSize: 13)),
        if (active) ...[
          const Spacer(),
          Icon(Icons.check, size: 14, color: tc.primary),
        ]
      ]),
    );
  }

  Widget _labelChip(String? value, String label) {
    final active = _filterLabel == value;
    return GestureDetector(
      onTap: () => setState(() => _filterLabel = value),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? Colors.white
              : Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
                color: active ? AppColors.g : Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notes, size: 52, color: tc.bd),
          const SizedBox(height: 12),
          Text(
            _searchQuery.isNotEmpty
                ? 'No notes match "$_searchQuery"'
                : _filterLabel != null
                    ? 'No notes with label "$_filterLabel"'
                    : 'No notes yet.\nTap the + button to start writing.',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 13, color: tc.tx3, height: 1.6, fontFamily: 'Poppins'),
          ),
        ],
      ),
    );
  }

  // Menghitung berapa banyak checklist item dan berapa yang sudah dicentang
  // di dalam delta sebuah note. Item checklist di Quill delta ditandai lewat
  // attribute {'list': 'checked'} atau {'list': 'unchecked'} pada op newline.
  (int total, int done) _checklistStats(List<dynamic> delta) {
    var total = 0;
    var done = 0;
    for (final op in delta) {
      if (op is Map && op['attributes'] is Map) {
        final listVal = (op['attributes'] as Map)['list'];
        if (listVal == 'checked' || listVal == 'unchecked') {
          total++;
          if (listVal == 'checked') done++;
        }
      }
    }
    return (total, done);
  }

  Widget _buildNoteCard(NoteModel note) {
    String preview = '';
    List<String> imageNames = [];
    try {
      final doc = Document.fromJson(note.delta);
      preview = doc.toPlainText().trim();

      // Deteksi jika ada inline images dalam delta
      for (final op in note.delta) {
        if (op is Map && op.containsKey('insert') && op['insert'] is Map) {
          final insertMap = op['insert'] as Map;
          if (insertMap.containsKey('image')) {
            imageNames.add(insertMap['image'] as String);
          }
        }
      }
    } catch (_) {}
    if (preview.isEmpty) preview = 'Empty note';
    final hasImages = imageNames.isNotEmpty;
    final (checklistTotal, checklistDone) = _checklistStats(note.delta);
    final hasChecklist = checklistTotal > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tc.bg1,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: note.pinned ? tc.primary : tc.bd,
            width: note.pinned ? 1.5 : 1.0),
      ),
      child: InkWell(
        onTap: () => _openNote(note),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      if (note.pinned)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(Icons.push_pin,
                              size: 13, color: tc.primary),
                        ),
                      Expanded(
                        child: Text(
                          note.title.isEmpty ? 'Untitled' : note.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins',
                              color: tc.tx1),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      preview,
                      maxLines: hasImages ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          color: tc.tx3,
                          fontFamily: 'Poppins',
                          height: 1.5),
                    ),
                    if (hasImages) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.image, size: 12, color: tc.primary),
                          const SizedBox(width: 4),
                          Text(
                            '${imageNames.length} Image${imageNames.length == 1 ? '' : 's'} embedded',
                            style: TextStyle(
                                fontSize: 10,
                                color: tc.primary,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Poppins'),
                          ),
                        ],
                      ),
                    ],
                    if (hasChecklist) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            checklistDone == checklistTotal
                                ? Icons.check_circle
                                : Icons.check_circle_outline,
                            size: 12,
                            color: checklistDone == checklistTotal
                                ? tc.mint
                                : tc.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$checklistDone/$checklistTotal task${checklistTotal == 1 ? '' : 's'} done',
                            style: TextStyle(
                                fontSize: 10,
                                color: checklistDone == checklistTotal
                                    ? tc.mint
                                    : tc.primary,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Poppins'),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: checklistTotal == 0
                                    ? 0
                                    : checklistDone / checklistTotal,
                                minHeight: 4,
                                backgroundColor: tc.bg2,
                                color: checklistDone == checklistTotal
                                    ? tc.mint
                                    : tc.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (note.labels.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        children: note.labels
                            .map((l) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: tc.gl,
                                    borderRadius:
                                        BorderRadius.circular(6),
                                    border: Border.all(color: tc.bd),
                                  ),
                                  child: Text(l,
                                      style: TextStyle(
                                          fontSize: 9,
                                          color: tc.primary,
                                          fontFamily: 'Poppins',
                                          fontWeight:
                                              FontWeight.w600)),
                                ))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(note.date,
                        style: TextStyle(
                            fontSize: 10,
                            fontFamily: 'Poppins',
                            color: tc.tx3.withOpacity(0.6))),
                  ],
                ),
              ),
              if (hasImages) ...[
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    _resolveImageFile(imageNames.first),
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 50,
                      height: 50,
                      color: tc.bg2,
                      child: Icon(Icons.broken_image, size: 20, color: tc.tx3),
                    ),
                  ),
                ),
              ],
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      note.pinned
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                      color: note.pinned ? tc.primary : tc.tx3,
                      size: 18,
                    ),
                    onPressed: () => _togglePin(note),
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(),
                  ),
                  IconButton(
                    icon: Icon(Icons.copy_rounded,
                        color: tc.tx3, size: 18),
                    onPressed: () => _copyNoteCard(note),
                    tooltip: 'Salin catatan',
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline,
                        color: tc.tx3, size: 18),
                    onPressed: () => _deleteNote(note),
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeButton() {
    final themes = [
      {
        'key': 'light',
        'name': 'Light',
        'color1': Colors.white,
        'color2': const Color(0xFFF0F4F0)
      },
      {
        'key': 'dark',
        'name': 'Dark',
        'color1': const Color(0xFF1A1A2E),
        'color2': const Color(0xFF0D1526)
      },
      {
        'key': 'sepia',
        'name': 'Sepia',
        'color1': const Color(0xFFF5EFE6),
        'color2': const Color(0xFFE8DECE)
      },
    ];
    return PopupMenuButton<String>(
      initialValue: widget.themeStr,
      onSelected: widget.onThemeChange,
      icon: Icon(Icons.palette,
          color: Colors.white.withOpacity(0.87), size: 20),
      offset: const Offset(0, 44),
      color: tc.bg1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => themes.map((t) {
        final active = t['key'] == widget.themeStr;
        return PopupMenuItem<String>(
          value: t['key'] as String,
          child: Row(children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: tc.bd, width: 1.5),
                gradient: LinearGradient(
                  colors: [
                    t['color1'] as Color,
                    t['color2'] as Color
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(t['name'] as String,
                    style: TextStyle(
                        color: active ? tc.primary : tc.tx1,
                        fontWeight: active
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontFamily: 'Poppins',
                        fontSize: 12))),
            if (active)
              Icon(Icons.check_circle, color: tc.primary, size: 16),
          ]),
        );
      }).toList(),
    );
  }
}

// Helper kecil buat opsi di dalam bottom sheet Font/Font Size/Heading.
class _PickerOption {
  final String label;
  final VoidCallback onTap;
  const _PickerOption({required this.label, required this.onTap});
}

// ─── Editor ───────────────────────────────────────────────────────────────────

class _NoteEditor extends StatefulWidget {
  final NoteModel note;
  final String themeStr;
  final void Function(NoteModel) onSave;
  final VoidCallback onDiscard;
  final VoidCallback onDelete;

  const _NoteEditor({
    super.key,
    required this.note,
    required this.themeStr,
    required this.onSave,
    required this.onDiscard,
    required this.onDelete,
  });

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late QuillController _controller;
  late TextEditingController _titleCtrl;
  late FocusNode _titleFocus;
  late FocusNode _editorFocus;
  late ScrollController _editorScrollController;
  final _imagePicker = ImagePicker();

  List<String> _labels = [];
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.note.title);
    _labels = [...widget.note.labels];
    _titleFocus = FocusNode();
    _editorFocus = FocusNode();
    _editorScrollController = ScrollController();

    _initQuill();
  }

  Future<void> _initQuill() async {
    try {
      final restoredDelta = await _restoreSandboxPaths(widget.note.delta);
      _controller = QuillController(
        document: Document.fromJson(restoredDelta),
        selection: const TextSelection.collapsed(offset: 0),
      );
    } catch (_) {
      _controller = QuillController(
        document: Document(),
        selection: const TextSelection.collapsed(offset: 0),
      );
    }

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });

      // Fokus ke judul SATU KALI saja untuk note baru (judul kosong).
      // Pakai FocusNode manual + addPostFrameCallback (bukan `autofocus:`)
      // supaya tidak ke-trigger ulang tiap kali _NoteEditorState rebuild.
      if (widget.note.title.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _titleFocus.requestFocus();
        });
      }
    }
  }

  @override
  void dispose() {
    if (_isInitialized) {
      _controller.dispose();
    }
    _titleCtrl.dispose();
    _titleFocus.dispose();
    _editorFocus.dispose();
    _editorScrollController.dispose();
    super.dispose();
  }

  ThemeColors get tc => ThemeColors(widget.themeStr);

  Future<void> _save() async {
    if (!_isInitialized) return;

    final rawDelta = _controller.document.toDelta().toJson();
    final sanitizedDelta = await _sanitizeSandboxPaths(rawDelta);

    final updated = widget.note
      ..title = _titleCtrl.text.trim().isEmpty ? 'Untitled' : _titleCtrl.text.trim()
      ..delta = sanitizedDelta
      ..date = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())
      ..labels = _labels;
    widget.onSave(updated);
  }

  void _copyNote() {
    if (!_isInitialized) return;
    final delta = _controller.document.toDelta().toJson();
    final title = _titleCtrl.text.trim();
    final formatted = quillDeltaToFormattedText(delta, title: title);
    Clipboard.setData(ClipboardData(text: formatted));
    HapticFeedback.lightImpact();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Catatan disalin dengan format rapi (siap kirim ke WA)',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 12.5),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1B5E20),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
          source: source, imageQuality: 85);
      if (picked == null || !_isInitialized) return;

      final appDir = await getApplicationDocumentsDirectory();
      final imgDir = Directory('${appDir.path}/note_images');
      if (!await imgDir.exists()) await imgDir.create(recursive: true);

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}';
      final savedFile =
          await File(picked.path).copy('${imgDir.path}/$fileName');

      // Sisipkan gambar tepat pada posisi kursor ketik saat ini secara inline.
      // Kalau editor belum pernah difokus (selection masih -1, misalnya
      // langsung tap tombol gambar tanpa nge-tap body dulu), fallback ke
      // akhir dokumen supaya tidak crash.
      final rawOffset = _controller.selection.baseOffset;
      final index = rawOffset >= 0
          ? rawOffset
          : (_controller.document.length - 1).clamp(0, _controller.document.length);
      _controller.document.insert(index, BlockEmbed.image(savedFile.path));

      // Tambahkan baris caption/deskripsi di bawah gambar (gaya mirip Google
      // Docs: teks placeholder italic yang langsung ke-select, tinggal ketik
      // buat menggantinya dengan deskripsi gambar).
      const captionPlaceholder = 'Tulis deskripsi gambar di sini...';
      _controller.document.insert(index + 1, '\n$captionPlaceholder\n');
      _controller.formatText(index + 2, captionPlaceholder.length, Attribute.italic);

      // FIX: updateSelection() + requestFocus() ditunda ke frame berikutnya
      // lewat addPostFrameCallback. Sebelumnya dipanggil langsung setelah
      // document.insert()/formatText() di atas, sehingga terjadi reentrant
      // layout (Flutter masih di tengah layout pass akibat perubahan
      // dokumen) yang memicu assertion '!_debugDoingThisLayout' dan
      // RenderBox-not-laid-out. updateSelection ikut ditunda karena ia bisa
      // memicu scroll-into-view yang juga butuh layout stabil.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.updateSelection(
          TextSelection(
            baseOffset: index + 2,
            extentOffset: index + 2 + captionPlaceholder.length,
          ),
          ChangeSource.local,
        );
        _editorFocus.requestFocus();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to add image: $e', style: const TextStyle(fontFamily: 'Poppins'))));
      }
    }
  }

  // ─── Font / Font Size / Header — bottom sheet custom ───────────────────
  // Diganti dari dropdown bawaan flutter_quill (lihat catatan di toolbar
  // Row) karena dropdown bawaannya kepotong/ketutup begitu toolbar ada di
  // bawah layar. Bottom sheet selalu buka dari bawah, jadi aman.

  void _showFontFamilyPicker() {
    const fonts = {
      'Default': 'Poppins',
      'Serif': 'serif',
      'Sans Serif': 'sans-serif',
      'Monospace': 'monospace',
    };
    _showPickerSheet(
      title: 'Font',
      options: fonts.entries
          .map((e) => _PickerOption(
                label: e.key,
                onTap: () => _controller
                    .formatSelection(Attribute.fromKeyValue('font', e.value)),
              ))
          .toList(),
    );
  }

  void _showFontSizePicker() {
    const sizes = {
      'Small': '12',
      'Normal': '15',
      'Medium': '18',
      'Large': '24',
      'Huge': '32',
    };
    _showPickerSheet(
      title: 'Font size',
      options: sizes.entries
          .map((e) => _PickerOption(
                label: e.key,
                onTap: () => _controller
                    .formatSelection(Attribute.fromKeyValue('size', e.value)),
              ))
          .toList(),
    );
  }

  void _showHeaderPicker() {
    _showPickerSheet(
      title: 'Heading',
      options: [
        _PickerOption(
            label: 'Normal', onTap: () => _controller.formatSelection(Attribute.header)),
        _PickerOption(
            label: 'Heading 1', onTap: () => _controller.formatSelection(Attribute.h1)),
        _PickerOption(
            label: 'Heading 2', onTap: () => _controller.formatSelection(Attribute.h2)),
        _PickerOption(
            label: 'Heading 3', onTap: () => _controller.formatSelection(Attribute.h3)),
      ],
    );
  }

  void _showPickerSheet({required String title, required List<_PickerOption> options}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: tc.bd, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(title,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                        color: tc.tx1)),
              ),
            ),
            const SizedBox(height: 4),
            ...options.map((o) => ListTile(
                  title: Text(o.label,
                      style: TextStyle(
                          fontSize: 14, fontFamily: 'Poppins', color: tc.tx1)),
                  onTap: () {
                    Navigator.pop(context);
                    o.onTap();
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: tc.bd,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.photo_library, color: tc.primary),
              title:
                  Text('Gallery', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt, color: tc.primary),
              title:
                  Text('Camera', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showLabelEditor() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: tc.bd,
                      borderRadius: BorderRadius.circular(2))),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text('Labels',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Poppins',
                        color: tc.tx1)),
              ),
              if (_labels.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _labels
                        .map((l) => Chip(
                              label: Text(l,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontFamily: 'Poppins',
                                      color: tc.primary)),
                              backgroundColor: tc.gl,
                              side: BorderSide(color: tc.bd),
                              deleteIcon: Icon(Icons.close,
                                  size: 14, color: tc.tx3),
                              onDeleted: () {
                                setModal(() => _labels.remove(l));
                                if (mounted) setState(() {});
                              },
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ))
                        .toList(),
                  ),
                ),
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      style:
                          TextStyle(color: tc.tx1, fontSize: 14, fontFamily: 'Poppins'),
                      decoration: InputDecoration(
                        hintText: 'Add label...',
                        hintStyle: TextStyle(color: tc.tx3, fontFamily: 'Poppins'),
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
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                      ),
                      onSubmitted: (v) {
                        final label = v.trim();
                        if (label.isNotEmpty &&
                            !_labels.contains(label)) {
                          setModal(() => _labels.add(label));
                          if (mounted) setState(() {});
                          ctrl.clear();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final label = ctrl.text.trim();
                      if (label.isNotEmpty &&
                          !_labels.contains(label)) {
                        setModal(() => _labels.add(label));
                        if (mounted) setState(() {});
                        ctrl.clear();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tc.primaryBg,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                    child: const Text('Add',
                        style: TextStyle(fontSize: 13, fontFamily: 'Poppins')),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tc.bg1,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Note',
            style: TextStyle(
                color: tc.tx1,
                fontSize: 15,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins')),
        content: Text('This cannot be undone.',
            style: TextStyle(color: tc.tx2, fontSize: 13, fontFamily: 'Poppins')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: tc.tx3, fontFamily: 'Poppins')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: Colors.red, fontFamily: 'Poppins')),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        backgroundColor: tc.bg1,
        body: Center(
          child: CircularProgressIndicator(color: tc.primary),
        ),
      );
    }

    return PopScope(
      // Layar editor ini bukan route terpisah (cuma widget yang ditukar
      // lewat setState di NotesScreen), jadi tanpa PopScope, swipe-back /
      // gesture back sistem akan langsung nge-pop route ASLI di
      // belakangnya (yaitu keluar dari app), bukan menutup editor.
      // canPop: false supaya app TIDAK ikut ke-pop, lalu di
      // onPopInvoked kita jalankan _save() sendiri, yang otomatis
      // menutup editor dan balik ke daftar notes.
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        _save();
      },
      child: Scaffold(
        backgroundColor: tc.bg1,
        body: Column(
          children: [
            // ─── Top Bar ────────────────────────────────────────────────────────
            Container(
              color: AppColors.g,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 12, 6),
                child: Row(children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 22),
                    onPressed: _save,
                    tooltip: 'Save & back',
                  ),
                  Expanded(
                    child: TextField(
                      controller: _titleCtrl,
                      focusNode: _titleFocus,
                      cursorColor: Colors.white,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                          color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Note Title...',
                        hintStyle: TextStyle(color: Colors.white38, fontFamily: 'Poppins'),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _editorFocus.requestFocus(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.label_outline,
                        color: Colors.white70, size: 20),
                    onPressed: _showLabelEditor,
                    tooltip: 'Labels',
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded,
                        color: Colors.white70, size: 20),
                    onPressed: _copyNote,
                    tooltip: 'Salin catatan (format WA / Notepad)',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.white54, size: 20),
                    onPressed: _confirmDelete,
                    tooltip: 'Delete note',
                  ),
                ]),
              ),
            ),
          ),

          // ─── Visual Rich Editor (With Inline Image support) ───────────────────
          Expanded(
            child: Container(
              color: tc.bg1,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: QuillEditor(
                controller: _controller,
                focusNode: _editorFocus,
                scrollController: _editorScrollController,
                config: QuillEditorConfig(
                  placeholder: 'Start writing your note here...',
                  padding: EdgeInsets.zero,
                  autoFocus: false,
                  expands: true,
                  embedBuilders: FlutterQuillEmbeds.editorBuilders(),
                  contextMenuBuilder: (context, rawEditorState) {
                    final buttonItems = rawEditorState.contextMenuButtonItems.map((item) {
                      if (item.type == ContextMenuButtonType.copy) {
                        return ContextMenuButtonItem(
                          type: ContextMenuButtonType.copy,
                          label: item.label,
                          onPressed: () {
                            final sel = _controller.selection;
                            if (!sel.isCollapsed) {
                              final sliceDelta = _controller.document.toDelta().slice(sel.start, sel.end);
                              final formatted = quillDeltaToFormattedText(sliceDelta.toJson());
                              Clipboard.setData(ClipboardData(text: formatted));
                              rawEditorState.hideToolbar();
                              HapticFeedback.lightImpact();
                              ScaffoldMessenger.of(context).hideCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Teks disalin dengan format rapi (siap kirim ke WA)', style: TextStyle(fontFamily: 'Poppins')),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            } else {
                              item.onPressed?.call();
                            }
                          },
                        );
                      } else if (item.type == ContextMenuButtonType.cut) {
                        return ContextMenuButtonItem(
                          type: ContextMenuButtonType.cut,
                          label: item.label,
                          onPressed: () {
                            final sel = _controller.selection;
                            if (!sel.isCollapsed) {
                              final sliceDelta = _controller.document.toDelta().slice(sel.start, sel.end);
                              final formatted = quillDeltaToFormattedText(sliceDelta.toJson());
                              Clipboard.setData(ClipboardData(text: formatted));
                              _controller.replaceText(sel.start, sel.end - sel.start, '', TextSelection.collapsed(offset: sel.start));
                              rawEditorState.hideToolbar();
                              HapticFeedback.lightImpact();
                            } else {
                              item.onPressed?.call();
                            }
                          },
                        );
                      }
                      return item;
                    }).toList();

                    return TextFieldTapRegion(
                      child: AdaptiveTextSelectionToolbar.buttonItems(
                        buttonItems: buttonItems,
                        anchors: rawEditorState.contextMenuAnchors,
                      ),
                    );
                  },
                  customStyles: DefaultStyles(
                    paragraph: DefaultTextBlockStyle(
                      TextStyle(
                          fontSize: 15,
                          color: tc.tx1,
                          height: 1.6,
                          fontFamily: 'Poppins'),
                      const HorizontalSpacing(0, 0),
                      const VerticalSpacing(0, 0),
                      const VerticalSpacing(0, 0),
                      null,
                    ),
                    h1: DefaultTextBlockStyle(
                      TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: tc.tx1,
                          fontFamily: 'Poppins',
                          height: 1.4),
                      const HorizontalSpacing(0, 0),
                      const VerticalSpacing(8, 4),
                      const VerticalSpacing(0, 0),
                      null,
                    ),
                    h2: DefaultTextBlockStyle(
                      TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: tc.tx1,
                          fontFamily: 'Poppins',
                          height: 1.4),
                      const HorizontalSpacing(0, 0),
                      const VerticalSpacing(6, 4),
                      const VerticalSpacing(0, 0),
                      null,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ─── Bottom Toolbar ─────────────────────────────────────────────────
          // Toolbar ini dibangun MANUAL pakai widget-widget tombol individual
          // dari flutter_quill (bukan QuillSimpleToolbar yang sudah jadi
          // paket utuh). Alasannya:
          //
          // 1. QuillSimpleToolbar (multiRowsDisplay:false) SELALU membungkus
          //    dirinya sendiri dalam SingleChildScrollView horizontal. Kalau
          //    ditaruh di dalam SingleChildScrollView lain, jadi DUA
          //    scrollable bersarang di sumbu yang sama -> gesture Flutter
          //    "kejebak" di scrollable anak begitu mentok -> geser cuma bisa
          //    satu arah (bug awal).
          // 2. `customButtons` di QuillSimpleToolbarConfig itu SELALU
          //    dirender di akhir toolbar (dikonfirmasi dari dokumentasi
          //    resmi flutter_quill) — tidak ada parameter untuk naruh di
          //    depan.
          //
          // Solusinya: pakai widget tombol individual (QuillToolbarHistoryButton,
          // QuillToolbarToggleStyleButton, dkk — lihat
          // https://github.com/singerdmx/flutter-quill/blob/master/doc/custom_toolbar.md)
          // ditaruh manual dalam SATU Row + SATU SingleChildScrollView,
          // supaya urutannya bisa kita atur bebas (image/font/size/heading
          // duluan) dan cuma ada SATU scrollable untuk seluruh strip.
          //
          // CATATAN: tombol Alignment, Search, Subscript, dan Superscript
          // (yang sebelumnya aktif lewat QuillSimpleToolbarConfig) untuk
          // sementara TIDAK disertakan di sini, karena nama widget individual
          // resminya untuk fitur-fitur itu belum berhasil dikonfirmasi dari
          // dokumentasi — daripada menebak dan berisiko crash lagi seperti
          // sebelumnya, fitur ini dihilangkan dulu sampai dikonfirmasi.
          Container(
            decoration: BoxDecoration(
              color: tc.bg2,
              border: Border(top: BorderSide(color: tc.bd, width: 0.8)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // ── Tombol custom (bottom sheet) — TETAP di depan ──
                  IconButton(
                    icon: Icon(Icons.image_outlined, color: tc.tx2, size: 20),
                    tooltip: 'Add image',
                    onPressed: _showImagePicker,
                  ),
                  IconButton(
                    icon: Icon(Icons.font_download_outlined,
                        color: tc.tx2, size: 20),
                    tooltip: 'Font',
                    onPressed: _showFontFamilyPicker,
                  ),
                  IconButton(
                    icon: Icon(Icons.format_size, color: tc.tx2, size: 20),
                    tooltip: 'Font size',
                    onPressed: _showFontSizePicker,
                  ),
                  IconButton(
                    icon: Text('H',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                            color: tc.tx2)),
                    tooltip: 'Heading',
                    onPressed: _showHeaderPicker,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Undo / Redo ──
                  QuillToolbarHistoryButton(
                    isUndo: true,
                    controller: _controller,
                  ),
                  QuillToolbarHistoryButton(
                    isUndo: false,
                    controller: _controller,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Bold / Italic / Underline / Strikethrough ──
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.bold,
                  ),
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.italic,
                  ),
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.underline,
                  ),
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.strikeThrough,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Warna teks / background & Clear format ──
                  QuillToolbarColorButton(
                    controller: _controller,
                    isBackground: false,
                  ),
                  QuillToolbarColorButton(
                    controller: _controller,
                    isBackground: true,
                  ),
                  QuillToolbarClearFormatButton(
                    controller: _controller,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Checklist / Ordered list / Bullet list ──
                  QuillToolbarToggleCheckListButton(
                    controller: _controller,
                  ),
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.ol,
                  ),
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.ul,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Inline code / Quote ──
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.inlineCode,
                  ),
                  QuillToolbarToggleStyleButton(
                    controller: _controller,
                    attribute: Attribute.blockQuote,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Indent ──
                  QuillToolbarIndentButton(
                    controller: _controller,
                    isIncrease: true,
                  ),
                  QuillToolbarIndentButton(
                    controller: _controller,
                    isIncrease: false,
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 8,
                    endIndent: 8,
                    color: tc.bd,
                  ),
                  // ── Link ──
                  QuillToolbarLinkStyleButton(controller: _controller),
                ],
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }
}