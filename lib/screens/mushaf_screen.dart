// lib/screens/mushaf_screen.dart
import 'dart:async';
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';
import '../services/preferences_service.dart';
import '../services/quran_cache_service.dart';
import '../widgets/common_topbar.dart';
import '../widgets/ios_glass_confirm_dialog.dart';
import 'mushaf_book_screen.dart';

void _showGlassSnackBar({
  required BuildContext context,
  required IconData icon,
  required Color iconColor,
  required String title,
  required String subtitle,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  HapticFeedback.mediumImpact();
  messenger.showSnackBar(
    SnackBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      padding: EdgeInsets.zero,
      duration: const Duration(milliseconds: 2200),
      content: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xDD0F251E),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: iconColor.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
  );
}

double _arFontSize(String s) => const {'S': 22.0, 'M': 26.0, 'L': 30.0, 'XL': 35.0, 'XXL': 41.0, 'XXXL': 47.0}[s] ?? 26.0;

double _responsiveMushafFontSize(String s, double screenWidth) {
  final base = _arFontSize(s);
  final scale = (screenWidth / 390.0).clamp(0.84, 1.22);
  return (base * scale).clamp(18.0, 54.0);
}

TextAlign _mushafTextAlign(double effectiveFontSize, double availableWidth) {
  if (effectiveFontSize > 34.0 || availableWidth < 320.0) {
    return TextAlign.right;
  }
  return TextAlign.justify;
}

String _arabicIndic(int n) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) {
    final d = int.tryParse(c);
    return d == null ? c : digits[d];
  }).join();
}

String _cleanText(String text) {
  return text
      .replaceAll('\n', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const Map<int, String> _indoSurahMeaning = {
  1: 'Pembukaan',
  2: 'Sapi Betina',
  3: 'Keluarga Imran',
  4: 'Wanita',
  5: 'Hidangan',
  6: 'Binatang Ternak',
  7: 'Tempat Tertinggi',
  8: 'Harta Rampasan Perang',
  9: 'Pengampunan',
  10: 'Yunus',
  11: 'Hud',
  12: 'Yusuf',
  13: 'Guruh',
  14: 'Ibrahim',
  15: 'Al-Hijr',
  16: 'Lebah',
  17: 'Perjalanan Malam',
  18: 'Gua',
  19: 'Maryam',
  20: 'Ta Ha',
  21: 'Para Nabi',
  22: 'Haji',
  23: 'Orang-orang Mukmin',
  24: 'Cahaya',
  25: 'Pembeda',
  26: 'Para Penyair',
  27: 'Semut',
  28: 'Kisah-kisah',
  29: 'Laba-laba',
  30: 'Bangsa Rum',
  31: 'Luqman',
  32: 'Sujud',
  33: 'Golongan yang Bersekutu',
  34: 'Kaum Saba',
  35: 'Pencipta',
  36: 'Ya Sin',
  37: 'Yang Bersaf-saf',
  38: 'Sad',
  39: 'Rombongan',
  40: 'Yang Maha Pengampun',
  41: 'Yang Dijelaskan',
  42: 'Musyawarah',
  43: 'Perhiasan',
  44: 'Kabut',
  45: 'Yang Berlutut',
  46: 'Bukit-bukit Pasir',
  47: 'Muhammad',
  48: 'Kemenangan',
  49: 'Kamar-kamar',
  50: 'Qaf',
  51: 'Angin yang Menerbangkan',
  52: 'Bukit',
  53: 'Bintang',
  54: 'Bulan',
  55: 'Yang Maha Pengasih',
  56: 'Hari Kiamat',
  57: 'Besi',
  58: 'Wanita yang Mengajukan Gugatan',
  59: 'Pengusiran',
  60: 'Wanita yang Diuji',
  61: 'Barisan',
  62: 'Hari Jumat',
  63: 'Orang-orang Munafik',
  64: 'Hari Ditampakkan Kesalahan',
  65: 'Talak',
  66: 'Mengharamkan',
  67: 'Kerajaan',
  68: 'Pena',
  69: 'Hari Kiamat',
  70: 'Tempat-tempat Naik',
  71: 'Nuh',
  72: 'Jin',
  73: 'Orang yang Berselimut',
  74: 'Orang yang Berkemul',
  75: 'Hari Kiamat',
  76: 'Manusia',
  77: 'Malaikat yang Diutus',
  78: 'Berita Besar',
  79: 'Malaikat yang Mencabut',
  80: 'Ia Bermuka Masam',
  81: 'Menggulung',
  82: 'Terbelah',
  83: 'Orang-orang yang Curang',
  84: 'Terbelah',
  85: 'Gugusan Bintang',
  86: 'Yang Datang di Malam Hari',
  87: 'Yang Paling Tinggi',
  88: 'Hari Pembalasan',
  89: 'Fajar',
  90: 'Negeri',
  91: 'Matahari',
  92: 'Malam',
  93: 'Waktu Duha',
  94: 'Melapangkan',
  95: 'Buah Tin',
  96: 'Segumpal Darah',
  97: 'Kemuliaan',
  98: 'Bukti Nyata',
  99: 'Kegoncangan',
  100: 'Kuda Perang yang Berlari Kencang',
  101: 'Hari Kiamat',
  102: 'Bermegah-megahan',
  103: 'Masa',
  104: 'Pengumpat',
  105: 'Gajah',
  106: 'Suku Quraisy',
  107: 'Barang-barang yang Berguna',
  108: 'Nikmat yang Berlimpah',
  109: 'Orang-orang Kafir',
  110: 'Pertolongan',
  111: 'Gejolak Api',
  112: 'Memurnikan Keesaan Allah',
  113: 'Waktu Subuh',
  114: 'Manusia',
};

// Map untuk pencarian nama surah dalam berbagai bahasa
const Map<int, List<String>> _surahSearchKeywords = {
  1: ['al-fatihah', 'fatihah', 'pembukaan', 'fatehah'],
  2: ['al-baqarah', 'baqarah', 'sapi', 'sapi betina'],
  3: ['ali-imran', 'imran', 'keluarga imran'],
  4: ['an-nisa', 'nisa', 'wanita'],
  5: ['al-maidah', 'maidah', 'hidangan'],
  6: ['al-anam', 'anam', 'binatang ternak'],
  7: ['al-araf', 'araf', 'tempat tertinggi'],
  8: ['al-anfal', 'anfal', 'harta rampasan perang'],
  9: ['at-taubah', 'taubah', 'pengampunan'],
  10: ['yunus'],
  11: ['hud'],
  12: ['yusuf'],
  13: ['ar-rad', 'rad', 'guruh'],
  14: ['ibrahim'],
  15: ['al-hijr', 'hijr'],
  16: ['an-nahl', 'nahl', 'lebah'],
  17: ['al-isra', 'isra', 'perjalanan malam'],
  18: ['al-kahf', 'kahf', 'gua'],
  19: ['maryam'],
  20: ['ta-ha', 'taha'],
  21: ['al-anbiya', 'anbiya', 'para nabi'],
  22: ['al-hajj', 'hajj', 'haji'],
  23: ['al-muminun', 'muminun', 'orang-orang mukmin'],
  24: ['an-nur', 'nur', 'cahaya'],
  25: ['al-furqan', 'furqan', 'pembeda'],
  26: ['ash-shuara', 'shuara', 'para penyair'],
  27: ['an-naml', 'naml', 'semut'],
  28: ['al-qasas', 'qasas', 'kisah-kisah'],
  29: ['al-ankabut', 'ankabut', 'laba-laba'],
  30: ['ar-rum', 'rum', 'bangsa rum'],
  31: ['luqman'],
  32: ['as-sajdah', 'sajdah', 'sujud'],
  33: ['al-ahzab', 'ahzab', 'golongan yang bersekutu'],
  34: ['saba', 'kaum saba'],
  35: ['fatir', 'pencipta'],
  36: ['ya-sin', 'yasin', 'ya sin'],
  37: ['as-saffat', 'saffat', 'yang bersaf-saf'],
  38: ['sad'],
  39: ['az-zumar', 'zumar', 'rombongan'],
  40: ['ghafir', 'yang maha pengampun'],
  41: ['fussilat', 'yang dijelaskan'],
  42: ['ash-shura', 'shura', 'musyawarah'],
  43: ['az-zukhruf', 'zukhruf', 'perhiasan'],
  44: ['ad-dukhan', 'dukhan', 'kabut'],
  45: ['al-jathiyah', 'jathiyah', 'yang berlutut'],
  46: ['al-ahqaf', 'ahqaf', 'bukit-bukit pasir'],
  47: ['muhammad'],
  48: ['al-fath', 'fath', 'kemenangan'],
  49: ['al-hujurat', 'hujurat', 'kamar-kamar'],
  50: ['qaf'],
  51: ['adh-dhariyat', 'dhariyat', 'angin yang menerbangkan'],
  52: ['at-tur', 'tur', 'bukit'],
  53: ['an-najm', 'najm', 'bintang'],
  54: ['al-qamar', 'qamar', 'bulan'],
  55: ['ar-rahman', 'rahman', 'yang maha pengasih'],
  56: ['al-waqiah', 'waqiah', 'hari kiamat'],
  57: ['al-hadid', 'hadid', 'besi'],
  58: ['al-mujadilah', 'mujadilah', 'wanita yang mengajukan gugatan'],
  59: ['al-hashr', 'hashr', 'pengusiran'],
  60: ['al-mumtahanah', 'mumtahanah', 'wanita yang diuji'],
  61: ['as-saff', 'saff', 'barisan'],
  62: ['al-jumuah', 'jumuah', 'hari jumat'],
  63: ['al-munafiqun', 'munafiqun', 'orang-orang munafik'],
  64: ['at-taghabun', 'taghabun', 'hari ditampakkan kesalahan'],
  65: ['at-talaq', 'talaq', 'talak'],
  66: ['at-tahrim', 'tahrim', 'mengharamkan'],
  67: ['al-mulk', 'mulk', 'kerajaan'],
  68: ['al-qalam', 'qalam', 'pena'],
  69: ['al-haqqah', 'haqqah', 'hari kiamat'],
  70: ['al-maarij', 'maarij', 'tempat-tempat naik'],
  71: ['nuh'],
  72: ['al-jinn', 'jinn', 'jin'],
  73: ['al-muzzammil', 'muzzammil', 'orang yang berselimut'],
  74: ['al-muddaththir', 'muddaththir', 'orang yang berkemul'],
  75: ['al-qiyamah', 'qiyamah', 'hari kiamat'],
  76: ['al-insan', 'insan', 'manusia'],
  77: ['al-mursalat', 'mursalat', 'malaikat yang diutus'],
  78: ['an-naba', 'naba', 'berita besar'],
  79: ['an-naziat', 'naziat', 'malaikat yang mencabut'],
  80: ['abasa', 'ia bermuka masam'],
  81: ['at-takwir', 'takwir', 'menggulung'],
  82: ['al-infitar', 'infitar', 'terbelah'],
  83: ['al-mutaffifin', 'mutaffifin', 'orang-orang yang curang'],
  84: ['al-inshiqaq', 'inshiqaq', 'terbelah'],
  85: ['al-buruj', 'buruj', 'gugusan bintang'],
  86: ['at-tariq', 'tariq', 'yang datang di malam hari'],
  87: ['al-ala', 'ala', 'yang paling tinggi'],
  88: ['al-ghashiyah', 'ghashiyah', 'hari pembalasan'],
  89: ['al-fajr', 'fajr', 'fajar'],
  90: ['al-balad', 'balad', 'negeri'],
  91: ['ash-shams', 'shams', 'matahari'],
  92: ['al-layl', 'layl', 'malam'],
  93: ['ad-duha', 'duha', 'waktu duha'],
  94: ['ash-sharh', 'sharh', 'melapangkan'],
  95: ['at-tin', 'tin', 'buah tin'],
  96: ['al-alaq', 'alaq', 'segumpal darah'],
  97: ['al-qadr', 'qadr', 'kemuliaan'],
  98: ['al-bayyinah', 'bayyinah', 'bukti nyata'],
  99: ['az-zalzalah', 'zalzalah', 'kegoncangan'],
  100: ['al-adiyat', 'adiyat', 'kuda perang yang berlari kencang'],
  101: ['al-qariah', 'qariah', 'hari kiamat'],
  102: ['at-takathur', 'takathur', 'bermegah-megahan'],
  103: ['al-asr', 'asr', 'masa'],
  104: ['al-humazah', 'humazah', 'pengumpat'],
  105: ['al-fil', 'fil', 'gajah'],
  106: ['quraysh', 'suku quraisy'],
  107: ['al-maun', 'maun', 'barang-barang yang berguna'],
  108: ['al-kawthar', 'kawthar', 'nikmat yang berlimpah'],
  109: ['al-kafirun', 'kafirun', 'orang-orang kafir'],
  110: ['an-nasr', 'nasr', 'pertolongan'],
  111: ['al-masad', 'masad', 'gejolak api'],
  112: ['al-ikhlas', 'ikhlas', 'memurnikan keesaan allah'],
  113: ['al-falaq', 'falaq', 'waktu subuh'],
  114: ['an-nas', 'nas', 'manusia'],
};

const List<String> _bismillahVariants = [
  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
  'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
  'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
];

String _stripDiacritics(String s) =>
    s.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED\u0670]'), '');

Map<String, String?> _splitBismillah(String text, int surah, int ayahNumber) {
  if (surah == 1 || surah == 9 || ayahNumber != 1) {
    return {'bismillah': null, 'rest': text};
  }

  final trimmed = text.trim();

  for (final b in _bismillahVariants) {
    if (trimmed.startsWith(b)) {
      final rest = trimmed.substring(b.length).trim();
      return {'bismillah': b, 'rest': rest};
    }
  }

  final strippedText = _stripDiacritics(trimmed);
  for (final b in _bismillahVariants) {
    final strippedB = _stripDiacritics(b);
    if (strippedText.startsWith(strippedB)) {
      final words = trimmed.split(' ');
      if (words.length >= 4) {
        final possibleBismillah = words.sublist(0, 4).join(' ');
        final strippedPossible = _stripDiacritics(possibleBismillah);
        if (strippedPossible == strippedB) {
          return {
            'bismillah': possibleBismillah,
            'rest': words.sublist(4).join(' '),
          };
        }
      }
    }
  }

  final words = trimmed.split(' ');
  if (words.length >= 4) {
    final firstWord = words[0];
    if (firstWord.contains('بسم') ||
        firstWord.contains('بِسْم') ||
        firstWord.contains('بِسۡم')) {
      return {
        'bismillah': words.sublist(0, 4).join(' '),
        'rest': words.sublist(4).join(' '),
      };
    }

    final firstFour = words.sublist(0, 4).join(' ');
    if (firstFour.contains('الله') ||
        firstFour.contains('ٱللَّهِ') ||
        firstFour.contains('الرَّحْمَٰن') ||
        firstFour.contains('ٱلرَّحۡمَٰن') ||
        firstFour.contains('الرَّحِيم') ||
        firstFour.contains('ٱلرَّحِيم')) {
      return {
        'bismillah': firstFour,
        'rest': words.sublist(4).join(' '),
      };
    }
  }

  if (trimmed.startsWith('بسم') ||
      trimmed.startsWith('بِسْم') ||
      trimmed.startsWith('بِسۡم')) {
    final allWords = trimmed.split(' ');
    if (allWords.length >= 4) {
      return {
        'bismillah': allWords.sublist(0, 4).join(' '),
        'rest': allWords.sublist(4).join(' '),
      };
    }
  }

  return {'bismillah': null, 'rest': text};
}

String _stripBismillahLatin(String latin, int surah, int ayah) {
  if (surah == 1 || surah == 9 || ayah != 1) return latin;
  final patterns = [
    RegExp(r'^bismillaah[a-z]*\s+rahmaan[a-z]*\s+rahii?m\s*[\.\-:,]?\s*', caseSensitive: false),
    RegExp(r'^bismillah[a-z]*\s+(?:hir\s+)?rahman[a-z]*\s+(?:nir\s+)?rahiim?\s*[\.\-:,]?\s*', caseSensitive: false),
    RegExp(r'^bismillah[a-z]*\s+ar-rahman\s+ar-rahim\s*[\.\-:,]?\s*', caseSensitive: false),
    RegExp(r'^bismill[a-z]+\s+[a-z\-]+\s+[a-z\-]+\s*[\.\-:,]?\s*', caseSensitive: false),
  ];
  for (final p in patterns) {
    if (p.hasMatch(latin)) {
      final stripped = latin.replaceFirst(p, '').trim();
      if (stripped.isNotEmpty) return stripped;
    }
  }
  return latin;
}

String _stripBismillahTranslation(String tr, int surah, int ayah) {
  if (surah == 1 || surah == 9 || ayah != 1) return tr;
  final patterns = [
    RegExp(r'^dengan\s+(?:menyebut\s+)?nama\s+allah\s+yang\s+maha\s+(?:pengasih|pemurah)[^,\.]*,\s*maha\s+penyayang[\.\s]*', caseSensitive: false),
    RegExp(r'^dengan\s+(?:menyebut\s+)?nama\s+allah\s+yang\s+maha\s+(?:pengasih|pemurah)[^,\.]*lagi\s+maha\s+penyayang[\.\s]*', caseSensitive: false),
    RegExp(r'^dengan\s+(?:menyebut\s+)?nama\s+allah[^,\.]*[\.\s]*', caseSensitive: false),
    RegExp(r'^in the name of allah[^,\.]*,\s*(?:the entirely merciful|the compassionate)[^,\.]*[\.\s]*', caseSensitive: false),
  ];
  for (final p in patterns) {
    if (p.hasMatch(tr)) {
      final stripped = tr.replaceFirst(p, '').trim();
      if (stripped.isNotEmpty) return stripped;
    }
  }
  return tr;
}

// ============================================================
// TAJWID — pewarnaan bacaan tajwid (opsional, non-default)
// ============================================================
//
// PENTING: edisi `quran-tajweed` dari api.alquran.cloud TIDAK
// mengembalikan HTML seperti `<tajweed class=x>..</tajweed>`.
// Yang dikembalikan adalah notasi bracket mentah, contoh untuk
// huruf pertama Bismillah:
//
//   [h:9421[ٱ]
//
// Polanya: [<kode_huruf>:<id_angka>[<teks_arab>]
// - <kode_huruf>  -> menentukan aturan tajwid apa (lihat map di
//   bawah, mis. 'h' = hamzah wasl, 'n' = mad thobii, dst)
// - <id_angka>    -> id referensi internal (tidak dipakai untuk
//   render, cukup dilewati)
// - <teks_arab>   -> potongan huruf/kata yang harus diberi warna
//
// Referensi resmi: https://alquran.cloud/tajweed-guide

/// Skema warna umum untuk aturan tajwid. Silakan sesuaikan warnanya
/// dengan referensi/buku tajwid yang biasa kamu pakai.
const Map<String, Color> _tajweedColors = {
  'ham_wasl': Color(0xFFAAAAAA), // hamzah wasl (tidak dibaca)
  'silent': Color(0xFFAAAAAA), // huruf yang tidak dibaca / disukunkan
  'laam_shamsiyah': Color(0xFFAAAAAA), // lam syamsiyah (tidak dibaca)
  'madda_normal': Color(0xFF26BFFD), // mad thobii (2 harakat)
  'madda_permissible': Color(0xFF1974D2), // mad jaiz / muttasil-munfasil
  'madda_necessary': Color(0xFFAA0000), // mad lazim (6 harakat)
  'madda_obligatory': Color(0xFF2144C1), // mad wajib (4-5 harakat)
  'qalaqah': Color(0xFFDD6B20), // qalqalah
  'ikhafa': Color(0xFFFF7E1E), // ikhfa haqiqi
  'ikhafa_shafawi': Color(0xFFD500B7), // ikhfa syafawi
  'iqlab': Color(0xFF26BFFD), // iqlab
  'idgham_ghunnah': Color(0xFF169777), // idgham bighunnah
  'idgham_wo_ghunnah': Color(0xFF169200), // idgham bilaghunnah
  'idgham_shafawi': Color(0xFF58B800), // idgham mimi
  'idgham_mutajanisayn': Color(0xFFA1A1A1), // idgham mutajanisain
  'idgham_mutaqaribayn': Color(0xFFA1A1A1), // idgham mutaqaribain
  'ghunnah': Color(0xFFFF7E1E), // ghunnah
};

/// Mapping dari kode huruf tunggal (format mentah API) ke nama kelas
/// warna di atas. Urutan & kode ini mengikuti parser resmi alquran.cloud.
const Map<String, String> _tajweedCodeToClass = {
  'h': 'ham_wasl',
  's': 'silent',
  'l': 'laam_shamsiyah',
  'n': 'madda_normal',
  'p': 'madda_permissible',
  'm': 'madda_necessary',
  'q': 'qalaqah',
  'o': 'madda_obligatory',
  'c': 'ikhafa_shafawi',
  'f': 'ikhafa',
  'w': 'idgham_shafawi',
  'i': 'iqlab',
  'a': 'idgham_ghunnah',
  'u': 'idgham_wo_ghunnah',
  'd': 'idgham_mutajanisayn',
  'b': 'idgham_mutaqaribayn',
  'g': 'ghunnah',
};

/// Cocokkan `[h:9421[ٱ]` -> group(1) = 'h', group(2) = 'ٱ'.
/// Bagian `:9421` (id referensi) bersifat opsional & diabaikan.
final RegExp _tajweedRawRegex =
    RegExp(r'\[([a-z])(?::[^\[\]]*)?\[([^\[\]]*)\]');

/// Ubah teks mentah ber-kode tajwid (format `[x:id[teks]` dari API
/// alquran.cloud) menjadi list InlineSpan berwarna sesuai aturan
/// tajwidnya.
List<InlineSpan> _tajweedSpans(
  String raw,
  TextStyle baseStyle,
  TapGestureRecognizer recognizer,
) {
  final spans = <InlineSpan>[];
  int last = 0;

  for (final m in _tajweedRawRegex.allMatches(raw)) {
    if (m.start > last) {
      final plain = raw
          .substring(last, m.start)
          .replaceAll('\n', ' ')
          .replaceAll(RegExp(r'\s+'), ' ');
      if (plain.isNotEmpty) {
        spans.add(TextSpan(text: plain, style: baseStyle, recognizer: recognizer));
      }
    }

    final code = m.group(1)!;
    final txt = (m.group(2) ?? '')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final cls = _tajweedCodeToClass[code];
    final color = cls != null ? _tajweedColors[cls] : null;

    if (txt.isNotEmpty) {
      spans.add(TextSpan(
        text: txt,
        style: baseStyle.copyWith(color: color ?? baseStyle.color),
        recognizer: recognizer,
      ));
    }
    last = m.end;
  }

  if (last < raw.length) {
    final plain = raw
        .substring(last)
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (plain.isNotEmpty) {
      spans.add(TextSpan(text: plain, style: baseStyle, recognizer: recognizer));
    }
  }

  if (spans.isEmpty) {
    // fallback kalau parsing gagal total (mis. teks tanpa tag sama sekali)
    spans.add(TextSpan(text: _cleanText(raw), style: baseStyle, recognizer: recognizer));
  } else {
    // Pastikan span pertama tidak diawali spasi berlebih dan span terakhir tidak diakhiri spasi
    final first = spans.first;
    if (first is TextSpan && first.text != null && first.text!.startsWith(' ')) {
      spans[0] = TextSpan(
        text: first.text!.trimLeft(),
        style: first.style,
        recognizer: first.recognizer,
      );
    }
    final lastSpan = spans.last;
    if (lastSpan is TextSpan && lastSpan.text != null && lastSpan.text!.endsWith(' ')) {
      spans[spans.length - 1] = TextSpan(
        text: lastSpan.text!.trimRight(),
        style: lastSpan.style,
        recognizer: lastSpan.recognizer,
      );
    }
  }
  return spans;
}


// ============================================================
// ICON KUSTOM — "TJ" (mode tajwid) & Garis
// ============================================================

class _TajweedIcon extends StatelessWidget {
  final bool active;
  const _TajweedIcon({required this.active});

  @override
  Widget build(BuildContext context) {
    final baseColor = active ? const Color(0xFF7ECBA8) : Colors.white;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'T',
          style: TextStyle(
            color: baseColor,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            fontFamily: 'Poppins',
            height: 1,
          ),
        ),
        const SizedBox(width: 1),
        Padding(
          padding: const EdgeInsets.only(bottom: 1),
          child: Text(
            'J',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              fontFamily: 'Poppins',
              height: 1,
            ),
          ),
        ),
      ],
    );
  }
}

// Icon "Garis" (garis buku catatan / notebook lines) — bentuk beberapa
// garis horizontal mirip icon lined-notebook, berubah warna hijau muda
// saat aktif (sama seperti pola active-state icon Tajwid).
class _GarisIcon extends StatelessWidget {
  final bool active;
  const _GarisIcon({required this.active});

  @override
  Widget build(BuildContext context) {
    final color = active ? const Color(0xFF7ECBA8) : Colors.white;
    return Icon(Icons.reorder_rounded, size: 18, color: color);
  }
}

// ============================================================
// LAST READ — dua status "terakhir dibaca" berdampingan
// ============================================================
// MUSHAF SCREEN (SURAH, PAGES, JUZ — 3 DATABASE TERPISAH)
// ============================================================
// Penanda "Terakhir Dibaca" dan Bookmark untuk Surah, Pages, dan Juz
// disimpan masing-masing di SharedPreferences secara terpisah melalui
// PreferencesService (lastReadSurah, lastReadPage, lastReadJuzEntry)
// dan tidak saling terhubung satu sama lain.

class MushafScreen extends StatefulWidget {
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;

  const MushafScreen({
    super.key,
    required this.themeStr,
    required this.fontSize,
    required this.onThemeChange,
    required this.onFontChange,
  });

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = false;
  int? _selectedJuz;
  List<Map<String, dynamic>> _surahList = [];
  bool _inReader = false;
  List<Map<String, dynamic>> _currentReader = [];
  int? _initialSurah;
  int? _initialAyah;

  int? _activeSurahNumber;
  String? _activeSurahName;

  // Menandai sumber pembukaan reader saat ini:
  // - null  -> dibuka dari tab Surah / Bookmark surah / "terakhir dibaca" versi surah
  // - <int> -> dibuka dari tab Juz (berisi nomor juznya) / "terakhir dibaca" versi juz
  // Dipakai untuk membedakan label & perilaku "Tandai sebagai terakhir dibaca".
  int? _sourceJuz;

  // Menentukan apakah reader boleh auto-sambung ke surah berikutnya saat
  // discroll ke bawah. `true` hanya untuk pembukaan dari tab Juz (karena
  // satu juz memang wajar mencakup beberapa surah). `false` untuk
  // pembukaan dari tab Surah, Bookmark, atau "Terakhir dibaca" — supaya
  // yang tampil cuma surah yang dipilih, tidak nyambung ke surah lain.
  bool _readerContinuous = true;
  bool _showNotebookLines = false;

  // Mode pewarnaan tajwid. Default OFF — hanya aktif kalau user tap
  // icon tajwid di topbar reader.
  bool _tajweedMode = false;

  bool _isDownloaded = false;
  bool _downloading = false;
  double _downloadProgress = 0.0;

  // ============================================================
  // FULLSCREEN READER TOPBAR (AUTO-HIDE ON SCROLL, TAP TO SHOW)
  // ============================================================
  bool _showReaderTopbar = true;
  Timer? _readerTopbarHideTimer;

  void _toggleReaderTopbar() {
    final next = !_showReaderTopbar;
    setState(() {
      _showReaderTopbar = next;
    });
    _readerTopbarHideTimer?.cancel();
    if (next) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      _readerTopbarHideTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && _showReaderTopbar) {
          _hideReaderTopbar();
        }
      });
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _hideReaderTopbar() {
    if (_showReaderTopbar) {
      _readerTopbarHideTimer?.cancel();
      setState(() => _showReaderTopbar = false);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _showReaderTopbarWithTimer() {
    if (!_showReaderTopbar) {
      setState(() => _showReaderTopbar = true);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _readerTopbarHideTimer?.cancel();
    _readerTopbarHideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _showReaderTopbar) {
        _hideReaderTopbar();
      }
    });
  }

  // Search variables
  String _searchQuery = '';
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  // Page tab variables
  List<Map<String, dynamic>> _pageList = [];
  String _pageSearchQuery = '';
  List<Map<String, dynamic>> _pageSearchResults = [];
  bool _isSearchingPage = false;
  final TextEditingController _pageSearchController = TextEditingController();
  final FocusNode _pageSearchFocusNode = FocusNode();

  ThemeColors get tc => ThemeColors(widget.themeStr);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _checkDownloadAndLoad();
    _loadPrefs();
    _searchController.addListener(_onSearchChanged);
    _pageSearchController.addListener(_onPageSearchChanged);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _tabController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _pageSearchController.removeListener(_onPageSearchChanged);
    _pageSearchController.dispose();
    _pageSearchFocusNode.dispose();
    _readerTopbarHideTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    _performSearch(_searchController.text);
  }

  void _performSearch(String query) {
    setState(() {
      _searchQuery = query;
      _isSearching = query.isNotEmpty;
      if (query.isEmpty) {
        _searchResults = [];
        return;
      }

      final lowerQuery = query.toLowerCase().trim();
      _searchResults = _surahList.where((surah) {
        final number = surah['number'] as int? ?? 0;
        final englishName = (surah['englishName'] as String? ?? '').toLowerCase();
        final indoName = _indoSurahMeaning[number]?.toLowerCase() ?? '';
        final keywords = _surahSearchKeywords[number] ?? [];

        // Check if query matches number
        if (lowerQuery == number.toString()) return true;

        // Check if query matches English name
        if (englishName.contains(lowerQuery)) return true;

        // Check if query matches Indonesian name
        if (indoName.contains(lowerQuery)) return true;

        // Check if query matches any keyword
        for (final keyword in keywords) {
          if (keyword.contains(lowerQuery) || lowerQuery.contains(keyword)) {
            return true;
          }
        }

        return false;
      }).toList();
    });
  }

  void _onPageSearchChanged() {
    _performPageSearch(_pageSearchController.text);
  }

  void _performPageSearch(String query) {
    setState(() {
      _pageSearchQuery = query;
      _isSearchingPage = query.isNotEmpty;
      if (query.isEmpty) {
        _pageSearchResults = [];
        return;
      }

      final lowerQuery = query.toLowerCase().trim();
      _pageSearchResults = _pageList.where((p) {
        final pageNum = p['page'] as int? ?? 0;
        final surahName = (p['surahName'] as String? ?? '').toLowerCase();
        final summary = (p['summary'] as String? ?? '').toLowerCase();

        // Match page number directly (e.g. "50", "hal 50", "halaman 50", "page 50", "pages 50")
        if (lowerQuery == pageNum.toString() ||
            lowerQuery == 'hal $pageNum' ||
            lowerQuery == 'hal. $pageNum' ||
            lowerQuery == 'halaman $pageNum' ||
            lowerQuery == 'page $pageNum' ||
            lowerQuery == 'pages $pageNum') {
          return true;
        }

        // Match surah name or summary
        if (surahName.contains(lowerQuery) || summary.contains(lowerQuery)) {
          return true;
        }

        return false;
      }).toList();
    });
  }

  Future<void> _checkDownloadAndLoad() async {
    final hasDownloaded = await QuranCacheService.instance.isQuranAllDownloaded();
    setState(() {
      _isDownloaded = hasDownloaded;
    });
    if (hasDownloaded) {
      setState(() => _loading = true);
      await QuranCacheService.instance.loadQuranAll();
      _loadSurahList();
      setState(() => _loading = false);
    }
  }

  void _loadSurahList() {
    setState(() {
      _surahList = QuranCacheService.instance.getSurahList();
      _pageList = QuranCacheService.instance.getPageList();
    });
  }

  List<Map<String, dynamic>> _fetchSurah(int surah) {
    return QuranCacheService.instance.getSurahAyahs(surah);
  }

  List<Map<String, dynamic>> _fetchJuz(int juz) {
    return QuranCacheService.instance.getJuzAyahs(juz);
  }

  Future<void> _pushReader(List<Map<String, dynamic>> list) async {
    if (list.isEmpty) return;
    setState(() {
      _currentReader = list;
      _inReader = true;
      _activeSurahNumber = null;
      _activeSurahName = null;
    });
    _showReaderTopbarWithTimer();
  }

  Future<void> _openSurahAndPush(int surah) async {
    final list = _fetchSurah(surah);
    setState(() {
      _initialSurah = surah;
      _initialAyah = null;
      // Dibuka dari tab Surah → kunci hanya di surah ini, jangan auto
      // nyambung ke surah berikutnya saat discroll ke bawah.
      _readerContinuous = false;
      _sourceJuz = null;
    });
    await _pushReader(list);
  }

  Future<void> _openPageAndPush(int page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => MushafBookPageScreen(
          initialPage: page,
          themeStr: widget.themeStr,
          fontSize: widget.fontSize,
          onThemeChange: widget.onThemeChange,
          onFontChange: widget.onFontChange,
        ),
      ),
    );
    await _loadPrefs();
    if (mounted) setState(() {});
  }

  Future<void> _openJuzAndPush(int juz) async {
    final list = _fetchJuz(juz);
    setState(() {
      _initialSurah = null;
      _initialAyah = null;
      // Dibuka dari tab Juz → wajar berisi beberapa surah, jadi boleh
      // auto nyambung ke surah berikutnya.
      _readerContinuous = true;
      _sourceJuz = juz;
    });
    await _pushReader(list);
  }

  Future<void> _loadPrefs() async {
    if (mounted) setState(() {});
  }

  // Reopen "terakhir dibaca" / bookmark versi Surah: reader terkunci
  // hanya di satu surah tersebut (perilaku lama, tidak berubah).
  Future<void> _openSurahAyah(int surah, int ayah) async {
    setState(() => _loading = true);
    final list = _fetchSurah(surah);
    setState(() => _loading = false);

    if (list.isNotEmpty) {
      setState(() {
        _currentReader = list;
        _initialSurah = surah;
        _initialAyah = ayah;
        _inReader = true;
        _activeSurahNumber = surah;
        _activeSurahName = QuranCacheService.instance.getSurahName(surah);
        // Dibuka dari Bookmark / Terakhir dibaca versi Surah → sama
        // seperti tab Surah, kunci di satu surah ini saja.
        _readerContinuous = false;
        _sourceJuz = null;
      });
      _showReaderTopbarWithTimer();
    }
  }

  // Reopen "terakhir dibaca" versi Halaman: buka mode buku di halaman tersebut
  Future<void> _openPageAyah(int page, int surah, int ayah) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => MushafBookPageScreen(
          initialPage: page,
          themeStr: widget.themeStr,
          fontSize: widget.fontSize,
          onThemeChange: widget.onThemeChange,
          onFontChange: widget.onFontChange,
        ),
      ),
    );
    await _loadPrefs();
    if (mounted) setState(() {});
  }

  // Reopen "terakhir dibaca" versi Juz: reader dibuka mencakup seluruh
  // ayat pada juz tersebut, dan tetap boleh nyambung ke surah lain
  // sesuai urutan juz (sama seperti saat pertama kali dibuka dari tab Juz).
  Future<void> _openJuzAyah(int juz, int surah, int ayah) async {
    setState(() => _loading = true);
    final list = _fetchJuz(juz);
    setState(() => _loading = false);

    if (list.isNotEmpty) {
      setState(() {
        _currentReader = list;
        _initialSurah = surah;
        _initialAyah = ayah;
        _inReader = true;
        _activeSurahNumber = surah;
        _activeSurahName = QuranCacheService.instance.getSurahName(surah);
        _readerContinuous = true;
        _sourceJuz = juz;
      });
      _showReaderTopbarWithTimer();
    }
  }

  Widget _buildDownloadScreen() {
    return Container(
      color: tc.bg3,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: tc.bg1,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tc.bd),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tc.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_download_rounded,
                  size: 48,
                  color: tc.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Al-Qur\'an Mode Offline',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: tc.tx1,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Unduh seluruh data Al-Qur\'an sekali saja untuk akses super cepat tanpa kuota internet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: tc.tx3,
                  fontFamily: 'Poppins',
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              if (_downloading) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _downloadProgress,
                    backgroundColor: tc.bd,
                    color: tc.primary,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Mengunduh... ${(_downloadProgress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: tc.primary,
                    fontFamily: 'Poppins',
                  ),
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: _startDownload,
                  icon: const Icon(Icons.download_rounded, color: Colors.white),
                  label: const Text(
                    'Unduh Sekarang (1.8 MB)',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tc.primaryBg,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startDownload() async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0.0;
    });

    try {
      await QuranCacheService.instance.downloadQuranAll(
        onProgress: (p) {
          setState(() {
            _downloadProgress = p;
          });
        },
      );
      setState(() {
        _isDownloaded = true;
        _downloading = false;
      });
      _loadSurahList();
      QuranCacheService.instance.startBackgroundDownload();
    } catch (e) {
      setState(() {
        _downloading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunduh data: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_inReader,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_inReader) {
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
          await _loadPrefs();
          setState(() {
            _inReader = false;
            _currentReader = [];
            _activeSurahNumber = null;
            _activeSurahName = null;
          });
        }
      },
      child: Scaffold(
        backgroundColor: tc.bg3,
        body: _inReader
            ? Stack(
                children: [
                  Positioned.fill(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is UserScrollNotification) {
                          if (notification.direction == ScrollDirection.reverse) {
                            // Scroll ke bawah -> sembunyikan topbar untuk fullscreen
                            _hideReaderTopbar();
                          } else if (notification.direction == ScrollDirection.forward) {
                            // Scroll ke atas -> tampilkan topbar
                            _showReaderTopbarWithTimer();
                          }
                        } else if (notification is ScrollUpdateNotification) {
                          final delta = notification.scrollDelta ?? 0;
                          if (delta > 8) {
                            _hideReaderTopbar();
                          } else if (delta < -14) {
                            _showReaderTopbarWithTimer();
                          }
                        }
                        return false;
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _toggleReaderTopbar,
                        child: MushafSwipeReader(
                          ayahs: _currentReader,
                          fontSize: widget.fontSize,
                          themeStr: widget.themeStr,
                          onThemeChange: widget.onThemeChange,
                          onFontChange: widget.onFontChange,
                          embedded: true,
                          initialSurah: _initialSurah,
                          initialAyah: _initialAyah,
                          continuousScroll: _readerContinuous,
                          showNotebookLines: _showNotebookLines,
                          tajweedMode: _tajweedMode,
                          sourceJuz: _sourceJuz,
                          onClose: (res) async {
                            SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
                            await _loadPrefs();
                            setState(() {
                              _inReader = false;
                              _currentReader = [];
                              _activeSurahNumber = null;
                              _activeSurahName = null;
                            });
                            if (res == 'goToBookmarks') {
                              _tabController.animateTo(0);
                            }
                          },
                          onLastReadChanged: () async {
                            await _loadPrefs();
                            if (mounted) setState(() {});
                          },
                          onActiveSurahChanged: (surah, name) {
                            if (!mounted) return;
                            if (_activeSurahNumber == surah) return;
                            setState(() {
                              _activeSurahNumber = surah;
                              _activeSurahName = name;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                  if (_loading) const Center(child: CircularProgressIndicator()),
                  // ============================================================
                  // TOPBAR READER (ANIMATED FLOATING GLASS OVERLAY)
                  // Otomatis tersembunyi saat discroll (mode fullscreen baca),
                  // dan muncul kembali saat layar disentuh atau discroll ke atas.
                  // ============================================================
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    top: _showReaderTopbar ? 0 : -(MediaQuery.of(context).padding.top + 60),
                    left: 0,
                    right: 0,
                    child: _buildReaderTopBar(tc),
                  ),
                ],
              )
            : Column(
                children: [
                  CommonTopBar(
                    title: 'Al-Qur\'an Mushaf',
                    subtitle: _selectedJuz != null ? 'Juz $_selectedJuz' : 'Pilih juz atau cari ayat',
                    themeStr: widget.themeStr,
                    fontSize: widget.fontSize,
                    onThemeChange: widget.onThemeChange,
                    onFontChange: widget.onFontChange,
                  ),
                  if (_isDownloaded)
                    Container(
                      color: tc.bg1,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: TabBar(
                        controller: _tabController,
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        dividerColor: Colors.transparent,
                        labelColor: tc.isDark ? AppColors.gDark : tc.arabicColor,
                        unselectedLabelColor: tc.tx2,
                        indicator: BoxDecoration(
                          color: (tc.isDark ? AppColors.gDark : tc.arabicColor).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, fontFamily: 'Poppins'),
                        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5, fontFamily: 'Poppins'),
                        tabs: const [
                          Tab(text: 'Bookmarks'),
                          Tab(text: 'Surah'),
                          Tab(text: 'Pages'),
                          Tab(text: 'Juz'),
                        ],
                      ),
                    )
                  else
                    const SizedBox(height: 10),
                  Expanded(
                    child: !_isDownloaded
                        ? _buildDownloadScreen()
                        : Stack(
                            children: [
                              TabBarView(
                                controller: _tabController,
                                children: [
                                  _buildBookmarksTab(tc),
                                  _buildSurahTab(tc),
                                  _buildHalamanTab(tc),
                                  _buildJuzTab(tc),
                                ],
                              ),
                              if (_loading) const Center(child: CircularProgressIndicator()),
                            ],
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildReaderTopBar(ThemeColors tc) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          color: const Color(0xDD1A4D3E),
          child: SafeArea(
            top: true,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 32),
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
                      await _loadPrefs();
                      setState(() {
                        _inReader = false;
                        _currentReader = [];
                        _activeSurahNumber = null;
                        _activeSurahName = null;
                      });
                    },
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 2, right: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _activeSurahName ??
                                (_currentReader.isNotEmpty ? 'Surah ${_currentReader.first['surah']}' : 'Mushaf'),
                            textAlign: TextAlign.left,
                            maxLines: 1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Ukuran font (seragam dengan fitur lain memakai ikon Tt / format_size).
                  PopupMenuButton<String>(
                    initialValue: widget.fontSize,
                    icon: const Icon(Icons.format_size, color: Colors.white, size: 18),
                    tooltip: 'Ukuran Font',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 32),
                    color: tc.bg2,
                    elevation: 8,
                    shadowColor: Colors.black.withValues(alpha: 0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: tc.bd.withValues(alpha: 0.2), width: 0.5),
                    ),
                    onSelected: (value) {
                      widget.onFontChange(value);
                    },
                    itemBuilder: (context) =>
                        ['S', 'M', 'L', 'XL', 'XXL', 'XXXL'].map((size) {
                      final active = size == widget.fontSize;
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
                              Icon(
                                Icons.check_circle_rounded,
                                color: tc.primary,
                                size: 18,
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  // Toggle mode tajwid ("TT") — default OFF, aktif hanya
                  // ketika icon ini ditekan.
                  IconButton(
                    icon: _TajweedIcon(active: _tajweedMode),
                    tooltip: 'Mode Tajwid',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 32),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() {
                        _tajweedMode = !_tajweedMode;
                      });
                    },
                  ),
                  // Toggle Garis (notebook lines) — icon sendiri, tap
                  // langsung nyala/mati tanpa buka menu dulu.
                  IconButton(
                    icon: _GarisIcon(active: _showNotebookLines),
                    tooltip: 'Garis',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 32),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() {
                        _showNotebookLines = !_showNotebookLines;
                      });
                    },
                  ),
                  // Pilihan Tema — icon sendiri, tap untuk buka
                  // pilihan Light / Dark / Sepia.
                  PopupMenuButton<String>(
                    initialValue: widget.themeStr,
                    onSelected: widget.onThemeChange,
                    icon: const Icon(Icons.palette_outlined, color: Colors.white, size: 18),
                    tooltip: 'Tema',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 32),
                    offset: const Offset(0, 36),
                    color: tc.bg2,
                    elevation: 8,
                    shadowColor: Colors.black.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: tc.bd.withOpacity(0.2), width: 0.5),
                    ),
                    itemBuilder: (context) {
                      final themes = [
                        {
                          'key': 'light',
                          'name': 'Light',
                          'color1': const Color(0xFFF5F7FA),
                          'color2': const Color(0xFFE8EDF2),
                        },
                        {
                          'key': 'dark',
                          'name': 'Dark',
                          'color1': const Color(0xFF1A1A2E),
                          'color2': const Color(0xFF16213E),
                        },
                        {
                          'key': 'sepia',
                          'name': 'Sepia',
                          'color1': const Color(0xFFF5EFE6),
                          'color2': const Color(0xFFE8DECE),
                        },
                      ];
                      return themes.map((t) {
                        final active = t['key'] == widget.themeStr;
                        return PopupMenuItem<String>(
                          value: t['key'] as String,
                          height: 40,
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: active ? tc.primary : tc.bd,
                                    width: active ? 2 : 1,
                                  ),
                                  gradient: LinearGradient(
                                    colors: [t['color1'] as Color, t['color2'] as Color],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  t['name'] as String,
                                  style: TextStyle(
                                    color: active ? tc.primary : tc.tx1,
                                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (active)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: tc.primary,
                                  size: 18,
                                ),
                            ],
                          ),
                        );
                      }).toList();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookmarksTab(ThemeColors tc) {
    final bmSurah = PreferencesService.instance.bookmarksSurah;
    final bmPage = PreferencesService.instance.bookmarksPage;
    final bmJuz = PreferencesService.instance.bookmarksJuz;
    // Tiga database "terakhir dibaca" berdiri sendiri-sendiri: Surah, Pages, dan Juz.
    final lrSurah = PreferencesService.instance.lastReadSurah;
    final lrPage = PreferencesService.instance.lastReadPage;
    final lrJuz = PreferencesService.instance.lastReadJuzEntry;
    final hasLastRead = lrSurah != null || lrPage != null || lrJuz != null;
    final hasBookmarks = bmSurah.isNotEmpty || bmPage.isNotEmpty || bmJuz.isNotEmpty;
    return Container(
      color: tc.bg3,
      child: !hasBookmarks && !hasLastRead
          ? Center(
              child: Text('Belum ada bookmark',
                  style: TextStyle(color: tc.tx2, fontFamily: 'Poppins')),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              physics: const BouncingScrollPhysics(),
              children: [
                if (lrSurah != null) ...[
                  _listCard(
                    tc: tc,
                    icon: Icons.bookmark,
                    title: 'Terakhir dibaca Surah',
                    subtitle:
                        '${QuranCacheService.instance.getSurahName(lrSurah.surah)} : Ayat ${lrSurah.ayah}',
                    titleColor: tc.primary,
                    onTap: () async {
                      await _openSurahAyah(lrSurah.surah, lrSurah.ayah);
                    },
                  ),
                  const SizedBox(height: 4),
                ],
                if (lrPage != null) ...[
                  _listCard(
                    tc: tc,
                    icon: Icons.auto_stories_rounded,
                    title: 'Terakhir dibaca Pages',
                    subtitle:
                        'Page ${lrPage.page} · ${QuranCacheService.instance.getSurahName(lrPage.surah)} : Ayat ${lrPage.ayah}',
                    titleColor: tc.primary,
                    onTap: () async {
                      await _openPageAyah(lrPage.page, lrPage.surah, lrPage.ayah);
                    },
                  ),
                  const SizedBox(height: 4),
                ],
                if (lrJuz != null) ...[
                  _listCard(
                    tc: tc,
                    icon: Icons.menu_book_rounded,
                    title: 'Terakhir dibaca Juz',
                    subtitle:
                        'Juz ${lrJuz.juz} · ${QuranCacheService.instance.getSurahName(lrJuz.surah)} : Ayat ${lrJuz.ayah}',
                    titleColor: tc.primary,
                    onTap: () async {
                      await _openJuzAyah(lrJuz.juz, lrJuz.surah, lrJuz.ayah);
                    },
                  ),
                  const SizedBox(height: 4),
                ],
                ...bmSurah.map((k) {
                  final parts = k.split(':');
                  final s = int.tryParse(parts[0]);
                  final a = parts.length > 1 ? int.tryParse(parts[1]) : null;
                  final surahName = s != null ? QuranCacheService.instance.getSurahName(s) : 'Surah $s';
                  return _listCard(
                    tc: tc,
                    icon: Icons.bookmark_border_rounded,
                    title: '$surahName : Ayat ${a ?? ''}',
                    subtitle: 'Bookmark Surah · Surah ${s ?? ''} Ayat ${a ?? ''}',
                    onTap: () async {
                      if (s != null && a != null) {
                        await _openSurahAyah(s, a);
                      }
                    },
                  );
                }),
                ...bmPage.map((k) {
                  final parts = k.split(':');
                  final p = int.tryParse(parts[0]);
                  final s = parts.length > 1 ? int.tryParse(parts[1]) : null;
                  final a = parts.length > 2 ? int.tryParse(parts[2]) : null;
                  final surahName = s != null ? QuranCacheService.instance.getSurahName(s) : 'Surah $s';
                  return _listCard(
                    tc: tc,
                    icon: Icons.auto_stories_outlined,
                    title: 'Page ${p ?? ''} · $surahName : Ayat ${a ?? ''}',
                    subtitle: 'Bookmark Pages · Halaman ${p ?? ''}',
                    onTap: () async {
                      if (p != null && s != null && a != null) {
                        await _openPageAyah(p, s, a);
                      }
                    },
                  );
                }),
                ...bmJuz.map((k) {
                  final parts = k.split(':');
                  final j = int.tryParse(parts[0]);
                  final s = parts.length > 1 ? int.tryParse(parts[1]) : null;
                  final a = parts.length > 2 ? int.tryParse(parts[2]) : null;
                  final surahName = s != null ? QuranCacheService.instance.getSurahName(s) : 'Surah $s';
                  return _listCard(
                    tc: tc,
                    icon: Icons.menu_book_outlined,
                    title: 'Juz ${j ?? ''} · $surahName : Ayat ${a ?? ''}',
                    subtitle: 'Bookmark Juz · Juz ${j ?? ''}',
                    onTap: () async {
                      if (j != null && s != null && a != null) {
                        await _openJuzAyah(j, s, a);
                      }
                    },
                  );
                }),
              ],
            ),
    );
  }

  Widget _listCard({
    required ThemeColors tc,
    required IconData icon,
    required String title,
    required String subtitle,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tc.bg1,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tc.bd),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tc.gl,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: tc.primary.withValues(alpha: tc.isDark ? 0.30 : 0.10),
                  width: 1,
                ),
              ),
              child: Icon(icon, size: 18, color: tc.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? tc.tx1,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: tc.tx3, fontFamily: 'Poppins'),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: tc.tx3),
          ],
        ),
      ),
    );
  }

  Widget _buildSurahTab(ThemeColors tc) {
    return Container(
      color: tc.bg3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
              decoration: InputDecoration(
                hintText: 'Cari surah (contoh: "Yasin", "Muhammad", "Al-Fatihah")',
                hintStyle: TextStyle(color: tc.tx3, fontSize: 13, fontFamily: 'Poppins'),
                filled: true,
                fillColor: tc.bg1,
                prefixIcon: Icon(Icons.search, color: tc.tx3, size: 18),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: tc.tx3, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _searchFocusNode.unfocus();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tc.bd),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tc.bd),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tc.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          Expanded(
            child: _isSearching && _searchQuery.isNotEmpty
                ? _buildSearchResults(tc)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    physics: const BouncingScrollPhysics(),
                    itemCount: _surahList.length,
                    itemBuilder: (_, i) {
                      final s = _surahList[i];
                      final number = (s['number'] as int?) ?? 0;
                      final latinName = (s['englishName'] as String?) ?? 'Surah $number';
                      final meaning = _indoSurahMeaning[number] ?? (s['englishNameTranslation'] as String?);
                      final ayatCount = s['numberOfAyahs'] ?? s['ayahs'];
                      return GestureDetector(
                        onTap: () => _openSurahAndPush(number),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tc.bg1,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tc.bd),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(color: tc.gl, borderRadius: BorderRadius.circular(10)),
                                child: Center(
                                  child: Text(
                                    '$number',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tc.arabicColor, fontFamily: 'Poppins'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      latinName,
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tc.tx1, fontFamily: 'Poppins'),
                                    ),
                                    if (meaning != null) ...[
                                      const SizedBox(height: 2),
                                        Text(
                                          meaning,
                                          style: TextStyle(fontSize: 11, color: tc.tx3, fontFamily: 'Poppins'),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: tc.arabicColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$ayatCount ayat',
                                  style: TextStyle(fontSize: 10, color: tc.arabicColor, fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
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

  Widget _buildSearchResults(ThemeColors tc) {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 48, color: tc.tx3.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              'Tidak ditemukan surah "${_searchQuery}"',
              style: TextStyle(
                fontSize: 14,
                color: tc.tx3,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Coba cari nama surah dalam bahasa Indonesia atau Inggris',
              style: TextStyle(
                fontSize: 12,
                color: tc.tx3.withOpacity(0.6),
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      physics: const BouncingScrollPhysics(),
      itemCount: _searchResults.length,
      itemBuilder: (_, i) {
        final s = _searchResults[i];
        final number = (s['number'] as int?) ?? 0;
        final latinName = (s['englishName'] as String?) ?? 'Surah $number';
        final meaning = _indoSurahMeaning[number] ?? (s['englishNameTranslation'] as String?);
        final ayatCount = s['numberOfAyahs'] ?? s['ayahs'];

        // Check if search query matches number for highlighting
        final isNumberMatch = _searchQuery == number.toString();

        return GestureDetector(
          onTap: () => _openSurahAndPush(number),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isNumberMatch ? tc.primary.withOpacity(0.08) : tc.bg1,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isNumberMatch ? tc.primary : tc.bd, width: isNumberMatch ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isNumberMatch ? tc.primary.withOpacity(0.15) : tc.gl,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '$number',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isNumberMatch ? tc.primary : tc.arabicColor,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        latinName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tc.tx1,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      if (meaning != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          meaning,
                          style: TextStyle(fontSize: 11, color: tc.tx3, fontFamily: 'Poppins'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: isNumberMatch ? tc.primary.withOpacity(0.12) : tc.arabicColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$ayatCount ayat',
                    style: TextStyle(
                      fontSize: 10,
                      color: isNumberMatch ? tc.primary : tc.arabicColor,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHalamanTab(ThemeColors tc) {
    final list = _isSearchingPage && _pageSearchQuery.isNotEmpty ? _pageSearchResults : _pageList;
    return Container(
      color: tc.bg3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _pageSearchController,
              focusNode: _pageSearchFocusNode,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
              decoration: InputDecoration(
                hintText: 'Cari halaman (contoh: "50", "Yasin", "Al-Kahf")',
                hintStyle: TextStyle(color: tc.tx3, fontSize: 13, fontFamily: 'Poppins'),
                filled: true,
                fillColor: tc.bg1,
                prefixIcon: Icon(Icons.search, color: tc.tx3, size: 18),
                suffixIcon: _pageSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: tc.tx3, size: 18),
                        onPressed: () {
                          _pageSearchController.clear();
                          _pageSearchFocusNode.unfocus();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tc.bd),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tc.bd),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tc.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          if (!_isSearchingPage || _pageSearchQuery.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: InkWell(
                onTap: () {
                  final page = PreferencesService.instance.lastReadPage?.page ?? 1;
                  _openPageAndPush(page);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        tc.primary.withOpacity(0.18),
                        tc.primary.withOpacity(0.06),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tc.primary.withOpacity(0.35), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: tc.primaryBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Buka Mushaf Mode Buku',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: tc.tx1,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'full-screen sejati & landscape 2 halaman',
                              style: TextStyle(
                                fontSize: 11,
                                color: tc.tx2,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios_rounded, size: 14, color: tc.primary),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 48, color: tc.tx3.withValues(alpha: 0.5)),
                        const SizedBox(height: 12),
                        Text(
                          'Halaman "$_pageSearchQuery" tidak ditemukan',
                          style: TextStyle(
                            fontSize: 14,
                            color: tc.tx3,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Masukkan nomor halaman antara 1 - 604 atau nama surah',
                          style: TextStyle(
                            fontSize: 12,
                            color: tc.tx3.withValues(alpha: 0.6),
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    physics: const BouncingScrollPhysics(),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final item = list[i];
                      final pageNum = item['page'] as int? ?? 1;
                      final summary = item['summary'] as String? ?? '';
                      final juz = item['juz'] as int? ?? 1;

                      return GestureDetector(
                        onTap: () => _openPageAndPush(pageNum),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tc.bg1,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tc.bd),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: tc.gl,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    '$pageNum',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: tc.arabicColor,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Halaman $pageNum',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: tc.tx1,
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      summary,
                                      style: TextStyle(fontSize: 11, color: tc.tx3, fontFamily: 'Poppins'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: tc.arabicColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Juz $juz',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: tc.arabicColor,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Poppins',
                                  ),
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

  Widget _buildJuzTab(ThemeColors tc) {
    return Container(
      color: tc.bg3,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.3,
        ),
        itemCount: 30,
        itemBuilder: (_, i) {
          final juz = i + 1;
          return GestureDetector(
            onTap: () => _openJuzAndPush(juz),
            child: Container(
              decoration: BoxDecoration(
                color: tc.bg1,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tc.bd),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$juz',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tc.arabicColor, fontFamily: 'Poppins'),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Juz',
                    style: TextStyle(fontSize: 10, color: tc.tx3, fontFamily: 'Poppins'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SurahBlock {
  final int surah;
  final List<Map<String, dynamic>> ayahs;
  _SurahBlock(this.surah, this.ayahs);
}

class MushafReader extends StatefulWidget {
  final List<Map<String, dynamic>> ayahs;
  final String fontSize;
  final String themeStr;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;
  final bool embedded;
  final void Function(String)? onClose;
  final void Function(int surah, String name)? onActiveSurahChanged;
  final void Function(int surah, int ayah)? onVisibleAyahChanged;
  final int? initialSurah;
  final int? initialAyah;
  final bool continuousScroll;
  final bool showNotebookLines;
  final bool tajweedMode;
  final int? sourceJuz;
  final VoidCallback? onLastReadChanged;

  const MushafReader({
    super.key,
    required this.ayahs,
    required this.fontSize,
    required this.themeStr,
    required this.onThemeChange,
    required this.onFontChange,
    this.embedded = false,
    this.onClose,
    this.onActiveSurahChanged,
    this.onVisibleAyahChanged,
    this.initialSurah,
    this.initialAyah,
    this.continuousScroll = true,
    this.showNotebookLines = false,
    this.tajweedMode = false,
    this.sourceJuz,
    this.onLastReadChanged,
  });

  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> {
  late List<Map<String, dynamic>> _ayahsAll;
  final Map<int, Map<String, dynamic>> _surahMeta = {};
  final List<TapGestureRecognizer> _recognizers = [];
  final ScrollController _scrollController = ScrollController();
  bool _loadingMore = false;
  bool _reachedEnd = false;

  final GlobalKey _listContainerKey = GlobalKey();
  final Map<int, GlobalKey> _headerKeys = {};
  final Map<int, GlobalKey> _blockParagraphKeys = {};
  final Map<String, ({int surah, int ayah, int offset})> _ayahCharOffsets = {};
  int? _activeSurah;

  static const Color _bookmarkHighlight = Color(0xFFFFF176);

  ThemeColors get tc => ThemeColors(widget.themeStr);

  @override
  void initState() {
    super.initState();
    _ayahsAll = List.from(widget.ayahs);
    // Jika mode tidak continuous (dari tab Surah/Bookmark), langsung
    // tandai sudah "mentok akhir" supaya listener scroll tidak pernah
    // memicu _loadNextSurah() dan surah lain tidak ikut nyambung.
    _reachedEnd = !widget.continuousScroll;
    for (final s in _ayahsAll.map((a) => a['surah'] as int?).whereType<int>().toSet()) {
      _loadSurahMeta(s);
    }
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      _updateActiveSurah();
      if (_loadingMore || _reachedEnd || !widget.continuousScroll) return;
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 400) {
        _loadNextSurah();
      }
    });

    _initAyahKeys();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateActiveSurah();
      _scrollToInitialAyah();
    });

    // Kalau reader dibuka saat mode tajwid sudah aktif, langsung ambil
    // teks ber-tag untuk surah-surah yang tampil.
    _ensureTajweedLoaded();
  }

  // Mengambil (dan meng-cache) teks tajwid untuk semua surah yang
  // sedang tampil di reader ini. Tidak melakukan apa-apa kalau mode
  // tajwid sedang OFF.
  Future<void> _ensureTajweedLoaded() async {
    if (!widget.tajweedMode) return;
    final surahs = _ayahsAll.map((a) => a['surah'] as int? ?? 0).toSet();
    for (final s in surahs) {
      if (s == 0 || TajweedFetcher.instance.hasSurah(s)) continue;
      await TajweedFetcher.instance.ensureSurah(s);
      if (mounted) setState(() {}); // refresh begitu data datang
    }
  }

  void _initAyahKeys() {
    _ayahCharOffsets.clear();
  }

  @override
  void didUpdateWidget(covariant MushafReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ayahs != oldWidget.ayahs) {
      setState(() {
        _ayahsAll = List.from(widget.ayahs);
        // Reset ke state awal sesuai mode continuous yang baru, bukan
        // selalu false — supaya konsisten dengan aturan di initState.
        _reachedEnd = !widget.continuousScroll;
      });
      _initAyahKeys();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateActiveSurah();
        _scrollToInitialAyah();
      });
      _ensureTajweedLoaded();
    } else if (widget.initialAyah != oldWidget.initialAyah) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToInitialAyah();
      });
    }

    // User baru saja menyalakan toggle tajwid → ambil datanya sekarang.
    if (widget.tajweedMode && !oldWidget.tajweedMode) {
      _ensureTajweedLoaded();
    }
  }

  double _targetReadAlignment(BuildContext context) {
    final mq = MediaQuery.of(context);
    final viewportH = mq.size.height;
    if (viewportH <= 0) return 0.44;
    final lineH = _arFontSize(widget.fontSize) * 2.35;
    final topChrome = mq.padding.top + 48.0;
    // Posisikan awal ayat sekitar 4 baris di bawah area atas layar (area tengah)
    // agar nyaman dibaca dan tidak tertutup topbar.
    final targetY = (topChrome + lineH * 3.8).clamp(viewportH * 0.40, viewportH * 0.50);
    return (targetY / viewportH).clamp(0.40, 0.50);
  }

  double? _ayahOffsetInScrollable(int surah, int ayah, double align) {
    if (!_scrollController.hasClients) return null;
    final containerBox =
        _listContainerKey.currentContext?.findRenderObject() as RenderBox?;
    if (containerBox == null || !containerBox.attached) return null;

    final keyStr = '$surah:$ayah';
    final info = _ayahCharOffsets[keyStr];
    final ro = _blockParagraphKeys[surah]?.currentContext?.findRenderObject();
    if (ro is RenderParagraph && ro.attached && info != null) {
      final caret = ro.getOffsetForCaret(
        TextPosition(offset: info.offset),
        Rect.zero,
      );
      final dyInContainer =
          ro.localToGlobal(Offset(0, caret.dy), ancestor: containerBox).dy;
      final targetY = containerBox.size.height * align;
      return (_scrollController.offset + dyInContainer - targetY)
          .clamp(0.0, _scrollController.position.maxScrollExtent);
    }
    return null;
  }

  void _scrollToInitialAyah() {
    if (widget.initialAyah == null || _ayahsAll.isEmpty) return;
    final targetSurah = widget.initialSurah ?? (_ayahsAll.first['surah'] as int);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      scrollToAyah(targetSurah, widget.initialAyah);
    });
  }

  void scrollToAyah(int? surah, int? ayah) {
    if (_ayahsAll.isEmpty || !mounted) return;
    final targetSurah = surah ?? (_ayahsAll.first['surah'] as int);
    final targetAyah = ayah ?? 1;
    final align = _targetReadAlignment(context);

    final exactOffset = _ayahOffsetInScrollable(targetSurah, targetAyah, align);
    if (exactOffset != null) {
      _scrollController.animateTo(
        exactOffset,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
      return;
    }

    final headerKey = _headerKeys[targetSurah];
    if (headerKey?.currentContext != null && targetAyah <= 1) {
      Scrollable.ensureVisible(
        headerKey!.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: align,
      );
    } else if (_scrollController.hasClients) {
      final blocks = _groupBlocks();
      final blockIdx = blocks.indexWhere((b) => b.surah == targetSurah);
      if (blockIdx != -1) {
        int ayahsBefore = 0;
        for (int i = 0; i < blockIdx; i++) {
          ayahsBefore += blocks[i].ayahs.length;
        }
        final approxByAyahs = ayahsBefore * 85.0 + blockIdx * 180.0;
        final maxScroll = _scrollController.position.maxScrollExtent;
        final approxOffset = approxByAyahs.clamp(0.0, maxScroll);
        _scrollController.jumpTo(approxOffset);

        void tryEnsure([int attempts = 4]) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final postOffset = _ayahOffsetInScrollable(
              targetSurah,
              targetAyah,
              _targetReadAlignment(context),
            );
            if (postOffset != null) {
              _scrollController.animateTo(
                postOffset,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeInOut,
              );
            } else if (_headerKeys[targetSurah]?.currentContext != null &&
                targetAyah <= 1) {
              Scrollable.ensureVisible(
                _headerKeys[targetSurah]!.currentContext!,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeInOut,
                alignment: _targetReadAlignment(context),
              );
            } else if (attempts > 0 && _scrollController.hasClients) {
              tryEnsure(attempts - 1);
            }
          });
        }

        tryEnsure();
      }
    }
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _updateActiveSurah() {
    if (!mounted) return;
    final containerBox = _listContainerKey.currentContext?.findRenderObject() as RenderBox?;
    if (containerBox == null || !containerBox.attached) return;

    final viewportHeight = containerBox.size.height;
    // Titik fokus baca: ~20-25% dari tepi atas viewport (nyaman untuk posisi mata pembaca)
    final focalY = (viewportHeight * 0.22).clamp(80.0, 200.0);

    int? bestSurah;
    int? bestAyah;
    double bestDy = -double.infinity;
    double minPositiveDy = double.infinity;
    int? firstVisibleSurah;
    int? firstVisibleAyah;

    _ayahCharOffsets.forEach((keyStr, info) {
      final ro =
          _blockParagraphKeys[info.surah]?.currentContext?.findRenderObject();
      if (ro is! RenderParagraph || !ro.attached) return;
      final caret = ro.getOffsetForCaret(
        TextPosition(offset: info.offset),
        Rect.zero,
      );
      final dy =
          ro.localToGlobal(Offset(0, caret.dy), ancestor: containerBox).dy;

      if (dy <= focalY) {
        if (dy > bestDy) {
          bestDy = dy;
          bestSurah = info.surah;
          bestAyah = info.ayah;
        }
      } else if (dy < minPositiveDy) {
        minPositiveDy = dy;
        firstVisibleSurah = info.surah;
        firstVisibleAyah = info.ayah;
      }
    });

    final chosenSurah = bestSurah ?? firstVisibleSurah ?? (_groupBlocks().isNotEmpty ? _groupBlocks().first.surah : null);
    final chosenAyah = bestAyah ?? firstVisibleAyah ?? 1;

    if (chosenSurah != null && chosenSurah != _activeSurah) {
      _activeSurah = chosenSurah;
      final name = (_surahMeta[chosenSurah]?['englishName'] as String?) ??
          'Surah $chosenSurah';
      if (mounted) setState(() {});
      widget.onActiveSurahChanged?.call(chosenSurah, name);
    }

    if (chosenSurah != null) {
      widget.onVisibleAyahChanged?.call(chosenSurah, chosenAyah);
    }
  }

  Future<void> _loadSurahMeta(int surah) async {
    if (_surahMeta.containsKey(surah)) return;
    final name = QuranCacheService.instance.getSurahName(surah);
    final arabicName = QuranCacheService.instance.getSurahArabicName(surah);
    final list = QuranCacheService.instance.getSurahAyahs(surah);

    final meta = {
      'arabic': arabicName,
      'englishName': name,
      'trans': _indoSurahMeaning[surah] ?? name,
      'count': list.length,
    };
    if (mounted) setState(() => _surahMeta[surah] = meta);
    if (_activeSurah == surah) {
      widget.onActiveSurahChanged?.call(surah, name);
    }
  }

  List<Map<String, dynamic>> _fetchSurah(int surah) {
    return QuranCacheService.instance.getSurahAyahs(surah);
  }

  Future<void> _loadNextSurah() async {
    if (!widget.continuousScroll) return;
    final currentMax = _ayahsAll.isEmpty
        ? 0
        : _ayahsAll.map((a) => a['surah'] as int? ?? 0).reduce((x, y) => x > y ? x : y);
    if (currentMax >= 114) {
      setState(() => _reachedEnd = true);
      return;
    }
    setState(() => _loadingMore = true);
    final next = currentMax + 1;
    final list = _fetchSurah(next);
    await _loadSurahMeta(next);
    if (!mounted) return;
    setState(() {
      if (list.isNotEmpty) _ayahsAll.addAll(list);
      _loadingMore = false;
      if (next >= 114) _reachedEnd = true;
    });
    _initAyahKeys();
    _ensureTajweedLoaded();
  }

  List<_SurahBlock> _groupBlocks() {
    final blocks = <_SurahBlock>[];
    for (final a in _ayahsAll) {
      final s = a['surah'] as int? ?? 0;
      if (blocks.isNotEmpty && blocks.last.surah == s) {
        blocks.last.ayahs.add(a);
      } else {
        blocks.add(_SurahBlock(s, [a]));
      }
    }
    return blocks;
  }

  String? _bismillahFor(_SurahBlock block) {
    if (block.ayahs.isEmpty) return null;
    final first = block.ayahs.first;
    final ayahNum = first['ayah'] as int? ?? 0;
    final split = _splitBismillah((first['text'] as String?) ?? '', block.surah, ayahNum);
    return split['bismillah'];
  }

  List<Map<String, dynamic>> _prepareBlockAyahs(_SurahBlock block) {
    if (block.ayahs.isEmpty) return block.ayahs;
    final first = block.ayahs.first;
    final ayahNum = first['ayah'] as int? ?? 0;
    final split = _splitBismillah((first['text'] as String?) ?? '', block.surah, ayahNum);
    if (split['bismillah'] == null) return block.ayahs;
    final updated = List<Map<String, dynamic>>.from(block.ayahs);
    updated[0] = {...first, 'text': split['rest']};
    return updated;
  }

  Widget _buildBismillahLine(String text, {double? fontSize}) {
    final effSize = fontSize ?? _arFontSize(widget.fontSize);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'ScheherazadeNew',
            fontSize: effSize * 0.9,
            fontWeight: FontWeight.w700,
            color: tc.arabicColor,
            height: 1.8,
          ),
        ),
      ),
    );
  }

  void showAyahActionsByKey(String key) => _showAyahActions(key);

  Future<void> _showAyahActions(String key) async {
    final parts = key.split(':');
    final s = int.tryParse(parts[0]) ?? 0;
    final a = int.tryParse(parts[1]) ?? 0;
    final surahName = QuranCacheService.instance.getSurahName(s);
    final isJuzMode = widget.sourceJuz != null;
    final juzForAyah = isJuzMode ? QuranCacheService.instance.getJuzForAyah(s, a) : null;
    final isBook = isJuzMode
        ? PreferencesService.instance.isJuzBookmarked(juzForAyah!, s, a)
        : PreferencesService.instance.isSurahBookmarked(s, a);
    await showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (sheetCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.menu_book_rounded, color: tc.primary),
              title: Text(
                isJuzMode ? '$surahName : Ayat $a • Juz $juzForAyah' : '$surahName : Ayat $a',
                style: TextStyle(color: tc.tx1, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
              ),
            ),
            Divider(color: tc.bd, height: 1),
            ListTile(
              leading: Icon(Icons.translate, color: tc.primary),
              title: Text('Lihat Terjemahan', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showAyahTranslationDrawer(key);
              },
            ),
            ListTile(
              leading: Icon(isBook ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded, color: tc.primary),
              title: Text(isBook ? 'Hapus dari bookmark' : 'Tambah ke bookmark', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () async {
                Navigator.pop(sheetCtx);
                if (isJuzMode) {
                  await PreferencesService.instance.toggleBookmarkJuz(juzForAyah!, s, a);
                } else {
                  await PreferencesService.instance.toggleBookmarkSurah(s, a);
                }
                widget.onLastReadChanged?.call();
                if (mounted) setState(() {});
                if (!mounted) return;
                _showGlassSnackBar(
                  context: context,
                  icon: isBook ? Icons.bookmark_remove_rounded : Icons.bookmark_added_rounded,
                  iconColor: isBook ? const Color(0xFFFFA726) : const Color(0xFF7ECBA8),
                  title: isBook ? 'Dihapus dari Bookmark' : 'Disimpan ke Bookmark',
                  subtitle: isJuzMode
                      ? 'Juz $juzForAyah • $surahName : Ayat $a'
                      : '$surahName : Ayat $a',
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.flag_rounded, color: tc.primary),
              title: Text('Tandai sebagai terakhir dibaca', style: TextStyle(color: tc.tx1, fontFamily: 'Poppins')),
              onTap: () async {
                Navigator.pop(sheetCtx);
                if (!mounted) return;
                final sNum = s;
                final aNum = a;

                if (isJuzMode) {
                  final jNum = juzForAyah!;
                  final prev = PreferencesService.instance.lastReadJuzEntry;
                  final prevLabel = prev != null
                      ? 'Juz ${prev.juz} • ${QuranCacheService.instance.getSurahName(prev.surah)} : Ayat ${prev.ayah}'
                      : null;

                  final confirmed = await showIosGlassMarkReadConfirmDialog(
                    context: context,
                    themeStr: widget.themeStr,
                    scopeLabel: 'Juz',
                    targetLabel: 'Juz $jNum • $surahName : Ayat $aNum',
                    previousLabel: prevLabel,
                  );
                  if (!confirmed || !mounted) return;

                  // Simpan HANYA ke database Juz (tidak menyentuh Surah maupun Pages)
                  await PreferencesService.instance.saveLastReadJuzEntry(jNum, sNum, aNum);
                  widget.onLastReadChanged?.call();
                  if (mounted) {
                    setState(() {});
                    scrollToAyah(sNum, aNum);
                  }
                  if (!mounted) return;
                  _showGlassSnackBar(
                    context: context,
                    icon: Icons.bookmark_added_rounded,
                    iconColor: const Color(0xFF7ECBA8),
                    title: 'Terakhir Dibaca Juz Ditandai',
                    subtitle: 'Juz $jNum • $surahName : Ayat $aNum',
                  );
                } else {
                  final prev = PreferencesService.instance.lastReadSurah;
                  final prevLabel = prev != null
                      ? '${QuranCacheService.instance.getSurahName(prev.surah)} : Ayat ${prev.ayah}'
                      : null;

                  final confirmed = await showIosGlassMarkReadConfirmDialog(
                    context: context,
                    themeStr: widget.themeStr,
                    scopeLabel: 'Surah',
                    targetLabel: '$surahName : Ayat $aNum',
                    previousLabel: prevLabel,
                  );
                  if (!confirmed || !mounted) return;

                  // Simpan HANYA ke database Surah (tidak menyentuh Pages maupun Juz)
                  await PreferencesService.instance.saveLastReadSurah(sNum, aNum);
                  widget.onLastReadChanged?.call();
                  if (mounted) {
                    setState(() {});
                    scrollToAyah(sNum, aNum);
                  }
                  if (!mounted) return;
                  _showGlassSnackBar(
                    context: context,
                    icon: Icons.bookmark_added_rounded,
                    iconColor: const Color(0xFF7ECBA8),
                    title: 'Terakhir Dibaca Surah Ditandai',
                    subtitle: '$surahName : Ayat $aNum',
                  );
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _showAyahTranslationDrawer(String key) async {
    final parts = key.split(':');
    final s = int.tryParse(parts[0]) ?? 0;
    final a = int.tryParse(parts[1]) ?? 0;
    final surahName = QuranCacheService.instance.getSurahName(s);
    final lang = PreferencesService.instance.lang;

    setState(() => _loadingMore = true);
    final data = await QuranCacheService.instance.fetchAyah(s, a, lang);
    if (!mounted) return;
    setState(() => _loadingMore = false);

    if (data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat terjemahan')),
      );
      return;
    }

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
                            Text(
                              '$surahName : Ayat $a',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: tc.tx1,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.copy_rounded),
                                  tooltip: 'Salin Ayat & Terjemah',
                                  onPressed: () async {
                                    final copyText = '$surahName : Ayat $a\n\n${data.arab}\n\n${data.latin.isNotEmpty ? "${data.latin}\n\n" : ""}"${data.tr}"';
                                    await Clipboard.setData(ClipboardData(text: copyText));
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text('Berhasil menyalin ayat & terjemah'),
                                        backgroundColor: tc.primaryBg,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Divider(color: tc.bd),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ListView(
                            physics: const BouncingScrollPhysics(),
                            children: [
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Text(
                                  data.arab,
                                  textAlign: TextAlign.right,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    fontFamily: 'ScheherazadeNew',
                                    fontSize: _arFontSize(widget.fontSize) * 0.9,
                                    height: 2.2,
                                    color: tc.tx1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (data.latin.isNotEmpty) ...[
                                Text(
                                  data.latin,
                                  textAlign: TextAlign.start,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: tc.arabicColor,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w500,
                                    fontFamily: 'Poppins',
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Text(
                                data.tr.isNotEmpty ? '"${data.tr}"' : '',
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  color: tc.tx1,
                                  fontFamily: 'Poppins',
                                  height: 1.6,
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

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  List<InlineSpan> _spansForAyahs(
    List<Map<String, dynamic>> ayahs,
    BuildContext context, {
    required double effectiveFontSize,
  }) {
    final baseColor = Theme.of(context).textTheme.bodyLarge?.color ?? tc.tx1;
    final spans = <InlineSpan>[];

    // Surah & Juz membaca database masing-masing secara terpisah (tidak saling terhubung).
    final isJuzMode = widget.sourceJuz != null;
    final lrSurah = isJuzMode ? null : PreferencesService.instance.lastReadSurah;
    final lrJuz = isJuzMode ? PreferencesService.instance.lastReadJuzEntry : null;
    final surahBookmarks = isJuzMode ? const <String>[] : PreferencesService.instance.bookmarksSurah;
    final juzBookmarks = isJuzMode ? PreferencesService.instance.bookmarksJuz : const <String>[];

    int charCursor = 0;

    for (int idx = 0; idx < ayahs.length; idx++) {
      final a = ayahs[idx];
      final key = '${a['surah']}:${a['ayah']}';
      final surahNumForCheck = a['surah'] as int? ?? 0;
      final ayahNumForCheck = a['ayah'] as int? ?? 0;
      final ayahJuz = isJuzMode ? ((a['juz'] as int?) ?? widget.sourceJuz!) : null;

      _ayahCharOffsets[key] = (
        surah: surahNumForCheck,
        ayah: ayahNumForCheck,
        offset: charCursor,
      );

      final isBook = isJuzMode
          ? juzBookmarks.contains('$ayahJuz:$surahNumForCheck:$ayahNumForCheck')
          : surahBookmarks.contains(key);

      final isLast = isJuzMode
          ? (lrJuz != null &&
              lrJuz.juz == ayahJuz &&
              lrJuz.surah == surahNumForCheck &&
              lrJuz.ayah == ayahNumForCheck)
          : (lrSurah != null &&
              lrSurah.surah == surahNumForCheck &&
              lrSurah.ayah == ayahNumForCheck);

      final recognizer = TapGestureRecognizer()..onTap = () => _showAyahActions(key);
      _recognizers.add(recognizer);

      final cleanText = _cleanText(a['text'] ?? '');
      final isDark = widget.themeStr == 'dark';
      final isSepia = widget.themeStr == 'sepia';
      final bgHighlight = isLast
          ? (isDark
              ? const Color(0xFF1E3A4C)
              : isSepia
                  ? const Color(0xFFD8E6F2)
                  : const Color.fromARGB(255, 208, 227, 240))
          : (isBook
              ? (isDark
                  ? const Color(0xFF3D3416)
                  : isSepia
                      ? const Color(0xFFF6E89E)
                      : _bookmarkHighlight)
              : null);

      final textColor = bgHighlight != null
          ? (isDark ? const Color(0xFFFFF8E1) : const Color(0xFF0D1117))
          : baseColor;
      final medallionColor = bgHighlight != null
          ? (isDark
              ? (isLast ? const Color(0xFF64B5F6) : const Color(0xFFFFD54F))
              : const Color(0xFF0D1117))
          : tc.arabicColor;

      final baseTextStyle = TextStyle(
        fontFamily: 'ScheherazadeNew',
        fontSize: effectiveFontSize,
        height: 2.3,
        color: textColor,
        backgroundColor: bgHighlight,
      );

      final tajweedText = widget.tajweedMode
          ? TajweedFetcher.instance.getAyahTagged(surahNumForCheck, ayahNumForCheck)
          : null;

      if (tajweedText != null) {
        final tSpans = _tajweedSpans(tajweedText, baseTextStyle, recognizer);
        for (final ts in tSpans) {
          spans.add(ts);
          if (ts is TextSpan && ts.text != null) {
            charCursor += ts.text!.length;
          }
        }
      } else {
        spans.add(TextSpan(
          text: cleanText,
          recognizer: recognizer,
          style: baseTextStyle,
        ));
        charCursor += cleanText.length;
      }

      // Penanda akhir ayat elegan bawaan tipografi Mushaf (U+06DD + angka Arab-Indic)
      // dalam satu TextSpan RTL murni (tanpa WidgetSpan) sehingga arah Bidi tetap tepat
      // dan jarak spasi justify merata alami.
      final markerText = '\u00A0\u06DD${_arabicIndic(ayahNumForCheck)}';
      spans.add(TextSpan(
        text: markerText,
        recognizer: recognizer,
        style: baseTextStyle.copyWith(
          color: medallionColor,
          fontWeight: FontWeight.w500,
        ),
      ));
      charCursor += markerText.length;

      if (idx < ayahs.length - 1) {
        spans.add(TextSpan(
          text: ' ',
          style: baseTextStyle.copyWith(backgroundColor: null),
        ));
        charCursor += 1;
      }
    }

    return spans;
  }

  Widget _buildSurahHeader(int surah, {bool isFirst = false, required double effectiveFontSize}) {
    final meta = _surahMeta[surah];
    final arabic = meta?['arabic'] as String? ?? '';
    final latinName = meta?['englishName'] as String? ?? 'Surah $surah';
    final count = meta?['count'] ?? '';
    final caption = meta == null ? 'Memuat...' : '$latinName · $count Ayat';

    return Padding(
      padding: EdgeInsets.fromLTRB(4, isFirst ? 4 : 18, 4, 4),
      child: Column(
        children: [
          if (!isFirst) ...[
            _endOfSurahMark(),
            const SizedBox(height: 10),
          ],
          _OrnateDivider(
            arabicName: arabic,
            latinCaption: caption,
            fontSize: effectiveFontSize,
            textColor: tc.arabicColor,
          ),
        ],
      ),
    );
  }

  Widget _endOfSurahMark() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 28, height: 1, color: tc.bd),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(shape: BoxShape.circle, color: tc.gl),
            child: Icon(Icons.check, size: 10, color: tc.primary),
          ),
        ),
        Container(width: 28, height: 1, color: tc.bd),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    _ayahCharOffsets.clear();
    final blocks = _groupBlocks();
    final activeMeta = _activeSurah != null ? _surahMeta[_activeSurah] : null;
    final activeTitle = (activeMeta?['englishName'] as String?) ??
        (_activeSurah != null ? 'Surah $_activeSurah' : 'Mushaf');

    final screenWidth = MediaQuery.sizeOf(context).width;
    final hPad = (screenWidth * 0.035).clamp(10.0, 20.0);
    final effectiveFontSize =
        _responsiveMushafFontSize(widget.fontSize, screenWidth);
    final paragraphAlign =
        _mushafTextAlign(effectiveFontSize, screenWidth - (hPad * 2) - 8);

    final content = blocks.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : Container(
            key: _listContainerKey,
            color: tc.bg1,
            child: ListView.builder(
              controller: _scrollController,
              cacheExtent: 1000,
              padding: EdgeInsets.fromLTRB(
                4,
                widget.embedded ? MediaQuery.of(context).padding.top + 52 : 12,
                4,
                24,
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: blocks.length + 1,
              itemBuilder: (context, i) {
                if (i == blocks.length) {
                  if (_loadingMore) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (_reachedEnd) {
                    if (widget.continuousScroll) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          children: [
                            _endOfSurahMark(),
                            const SizedBox(height: 10),
                            Text('Khatam — 30 Juz selesai', style: TextStyle(color: tc.tx3, fontSize: 12, fontFamily: 'Poppins')),
                          ],
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          _endOfSurahMark(),
                          const SizedBox(height: 10),
                          Text('Akhir Surah', style: TextStyle(color: tc.tx3, fontSize: 12, fontFamily: 'Poppins')),
                        ],
                      ),
                    );
                  }
                  return const SizedBox(height: 8);
                }

                final block = blocks[i];
                final bismillah = _bismillahFor(block);
                final paragraphAyahs = _prepareBlockAyahs(block);
                final headerKey = _headerKeys.putIfAbsent(block.surah, () => GlobalKey());
                final blockParaKey =
                    _blockParagraphKeys.putIfAbsent(block.surah, () => GlobalKey());

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyedSubtree(
                      key: headerKey,
                      child: _buildSurahHeader(
                        block.surah,
                        isFirst: i == 0,
                        effectiveFontSize: effectiveFontSize,
                      ),
                    ),
                    if (bismillah != null)
                      _buildBismillahLine(
                        bismillah,
                        fontSize: effectiveFontSize,
                      ),
                    MushafNotebookLines(
                      enabled: widget.showNotebookLines,
                      color: notebookLineColorForTheme(widget.themeStr),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: hPad,
                          vertical: 8,
                        ),
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: RichText(
                            key: blockParaKey,
                            textDirection: TextDirection.rtl,
                            textAlign: paragraphAlign,
                            softWrap: true,
                            text: TextSpan(
                              children: _spansForAyahs(
                                paragraphAyahs,
                                context,
                                effectiveFontSize: effectiveFontSize,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );

    if (widget.embedded) {
      return Container(
        color: tc.bg1,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: tc.bg1,
        foregroundColor: tc.tx1,
        centerTitle: true,
        title: Text(
          activeTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, fontFamily: 'Poppins'),
        ),
      ),
      body: content,
    );
  }
}

class _OrnateDivider extends StatelessWidget {
  final String arabicName;
  final String latinCaption;
  final double fontSize;
  final Color textColor;

  const _OrnateDivider({
    required this.arabicName,
    required this.latinCaption,
    required this.fontSize,
    required this.textColor,
  });

  static const _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: _buildLeftPattern(),
                ),
              ),
              _buildCenterMedallion(),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: _buildRightPattern(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              arabicName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: fontSize * 0.6 + 6,
                fontWeight: FontWeight.w700,
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 30, height: 2, color: _gold),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _gold,
                  border: Border.all(color: textColor, width: 1),
                ),
              ),
              Container(width: 30, height: 2, color: _gold),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            latinCaption,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor.withOpacity(0.6),
              fontSize: 10.5,
              fontWeight: FontWeight.w400,
              fontFamily: 'Poppins',
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _buildBottomPattern(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildLeftPattern() {
    const spacing = 1.5;
    return [
      Transform.rotate(
        angle: 0.785,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            border: Border.all(color: _gold, width: 1.2),
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
      SizedBox(width: spacing),
      _buildDecoratedLine(10),
      SizedBox(width: spacing),
      Transform.rotate(
        angle: 0.785,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            border: Border.all(color: _gold, width: 1.0),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
      SizedBox(width: spacing),
      _buildDecoratedLine(8),
      SizedBox(width: spacing),
      Transform.rotate(
        angle: 0.785,
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            border: Border.all(color: _gold.withOpacity(0.7), width: 0.8),
            borderRadius: BorderRadius.circular(0.5),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildRightPattern() {
    const spacing = 1.5;
    return [
      Transform.rotate(
        angle: 0.785,
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            border: Border.all(color: _gold.withOpacity(0.7), width: 0.8),
            borderRadius: BorderRadius.circular(0.5),
          ),
        ),
      ),
      SizedBox(width: spacing),
      _buildDecoratedLine(8),
      SizedBox(width: spacing),
      Transform.rotate(
        angle: 0.785,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            border: Border.all(color: _gold, width: 1.0),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
      SizedBox(width: spacing),
      _buildDecoratedLine(10),
      SizedBox(width: spacing),
      Transform.rotate(
        angle: 0.785,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            border: Border.all(color: _gold, width: 1.2),
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
    ];
  }

  Widget _buildDecoratedLine(double width) {
    return Row(
      children: [
        Container(width: width * 0.4, height: 1.0, color: _gold),
        Container(
          width: 2.5,
          height: 2.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _gold.withOpacity(0.5),
          ),
        ),
        Container(width: width * 0.4, height: 1.0, color: _gold),
      ],
    );
  }

  Widget _buildCenterMedallion() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _gold, width: 1.2),
            ),
          ),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _gold, width: 0.8),
            ),
          ),
          Transform.rotate(
            angle: 0.785,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                border: Border.all(color: _gold, width: 1.2),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ),
          Transform.rotate(
            angle: 0.785,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                border: Border.all(color: _gold, width: 0.8),
                borderRadius: BorderRadius.circular(0.5),
              ),
            ),
          ),
          Container(
            width: 2.5,
            height: 2.5,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: _gold,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBottomPattern() {
    final List<Widget> widgets = [];
    const count = 9;

    for (int i = 0; i < count; i++) {
      final isCenter = i == (count ~/ 2);
      final isNearCenter = (i - count ~/ 2).abs() <= 2;

      if (i > 0) {
        widgets.add(Container(
          width: isNearCenter ? 6 : 10,
          height: 0.5,
          color: _gold.withOpacity(isNearCenter ? 0.2 : 0.1),
        ));
      }

      if (isCenter) {
        widgets.add(Transform.rotate(
          angle: 0.785,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              border: Border.all(color: _gold, width: 1.0),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ));
      } else if (isNearCenter) {
        widgets.add(Transform.rotate(
          angle: 0.785,
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              border: Border.all(color: _gold.withOpacity(0.6), width: 0.6),
              borderRadius: BorderRadius.circular(0.5),
            ),
          ),
        ));
      } else {
        widgets.add(Container(
          width: 2,
          height: 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _gold.withOpacity(0.2),
          ),
        ));
      }
    }

    return widgets;
  }
}

class MushafSwipeReader extends StatefulWidget {
  final List<Map<String, dynamic>> ayahs;
  final String fontSize;
  final String themeStr;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;
  final bool embedded;
  final void Function(String)? onClose;
  final void Function(int surah, String name)? onActiveSurahChanged;
  final int? initialSurah;
  final int? initialAyah;
  final bool continuousScroll;
  final bool showNotebookLines;
  final bool tajweedMode;
  final int? sourceJuz;
  final VoidCallback? onLastReadChanged;

  const MushafSwipeReader({
    super.key,
    required this.ayahs,
    required this.fontSize,
    required this.themeStr,
    required this.onThemeChange,
    required this.onFontChange,
    this.embedded = false,
    this.onClose,
    this.onActiveSurahChanged,
    this.initialSurah,
    this.initialAyah,
    this.continuousScroll = true,
    this.showNotebookLines = false,
    this.tajweedMode = false,
    this.sourceJuz,
    this.onLastReadChanged,
  });

  @override
  State<MushafSwipeReader> createState() => _MushafSwipeReaderState();
}

class _MushafSwipeReaderState extends State<MushafSwipeReader> {
  late PageController _pageController;
  int _currentPage = 0;
  final GlobalKey<_MushafReaderState> _mushafKey = GlobalKey();
  final GlobalKey<_MushafTerjemahReaderState> _terjemahKey = GlobalKey();

  int? _syncedSurah;
  int? _syncedAyah;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _syncedSurah = widget.initialSurah ?? (widget.ayahs.isNotEmpty ? widget.ayahs.first['surah'] as int? : null);
    _syncedAyah = widget.initialAyah ?? (widget.ayahs.isNotEmpty ? widget.ayahs.first['ayah'] as int? : 1);
  }

  @override
  void didUpdateWidget(covariant MushafSwipeReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSurah != oldWidget.initialSurah || widget.initialAyah != oldWidget.initialAyah) {
      _syncedSurah = widget.initialSurah ?? _syncedSurah;
      _syncedAyah = widget.initialAyah ?? _syncedAyah;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (_currentPage == 0 && details.primaryDelta! > 12) {
          widget.onClose?.call('back');
        }
      },
      child: PageView(
        controller: _pageController,
        onPageChanged: (page) {
          setState(() {
            _currentPage = page;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (page == 1) {
              _terjemahKey.currentState?.scrollToAyah(_syncedSurah, _syncedAyah);
            } else if (page == 0) {
              _mushafKey.currentState?.scrollToAyah(_syncedSurah, _syncedAyah);
            }
          });
        },
        children: [
          MushafReader(
            key: _mushafKey,
            ayahs: widget.ayahs,
            fontSize: widget.fontSize,
            themeStr: widget.themeStr,
            onThemeChange: widget.onThemeChange,
            onFontChange: widget.onFontChange,
            embedded: widget.embedded,
            onClose: widget.onClose,
            onActiveSurahChanged: widget.onActiveSurahChanged,
            onVisibleAyahChanged: (surah, ayah) {
              if (_currentPage == 0) {
                _syncedSurah = surah;
                _syncedAyah = ayah;
              }
            },
            initialSurah: widget.initialSurah,
            initialAyah: widget.initialAyah,
            continuousScroll: widget.continuousScroll,
            showNotebookLines: widget.showNotebookLines,
            tajweedMode: widget.tajweedMode,
            sourceJuz: widget.sourceJuz,
            onLastReadChanged: () {
              setState(() {});
              widget.onLastReadChanged?.call();
            },
          ),
          MushafTerjemahReader(
            key: _terjemahKey,
            ayahs: widget.ayahs,
            fontSize: widget.fontSize,
            themeStr: widget.themeStr,
            continuousScroll: widget.continuousScroll,
            sourceJuz: widget.sourceJuz,
            initialSurah: widget.initialSurah,
            initialAyah: widget.initialAyah,
            onVisibleAyahChanged: (surah, ayah) {
              if (_currentPage == 1) {
                _syncedSurah = surah;
                _syncedAyah = ayah;
              }
            },
            onAyahTap: (key) {
              _mushafKey.currentState?.showAyahActionsByKey(key);
            },
          ),
        ],
      ),
    );
  }
}

class MushafTerjemahReader extends StatefulWidget {
  final List<Map<String, dynamic>> ayahs;
  final String fontSize;
  final String themeStr;
  final bool continuousScroll;
  final int? sourceJuz;
  final int? initialSurah;
  final int? initialAyah;
  final void Function(int surah, int ayah)? onVisibleAyahChanged;
  final void Function(String key)? onAyahTap;

  const MushafTerjemahReader({
    super.key,
    required this.ayahs,
    required this.fontSize,
    required this.themeStr,
    required this.continuousScroll,
    this.sourceJuz,
    this.initialSurah,
    this.initialAyah,
    this.onVisibleAyahChanged,
    this.onAyahTap,
  });

  @override
  State<MushafTerjemahReader> createState() => _MushafTerjemahReaderState();
}

class _MushafTerjemahReaderState extends State<MushafTerjemahReader> {
  bool _loading = true;
  List<AyahData> _translatedAyahs = [];
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _ayahKeys = {};
  int? _pendingScrollSurah;
  int? _pendingScrollAyah;

  @override
  void initState() {
    super.initState();
    _loadTranslations();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients || _translatedAyahs.isEmpty) return;

    final containerBox = context.findRenderObject() as RenderBox?;
    if (containerBox == null || !containerBox.attached) return;

    final viewportHeight = containerBox.size.height;
    final focalY = (viewportHeight * 0.22).clamp(80.0, 200.0);

    int? bestSurah;
    int? bestAyah;
    double bestDy = -double.infinity;
    double minPositiveDy = double.infinity;
    int? firstVisibleSurah;
    int? firstVisibleAyah;

    _ayahKeys.forEach((keyStr, key) {
      final ro = key.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.attached) return;
      final parts = keyStr.split(':');
      if (parts.length != 2) return;
      final s = int.tryParse(parts[0]);
      final a = int.tryParse(parts[1]);
      if (s == null || a == null) return;
      final dy = ro.localToGlobal(Offset.zero, ancestor: containerBox).dy;

      if (dy <= focalY) {
        if (dy > bestDy) {
          bestDy = dy;
          bestSurah = s;
          bestAyah = a;
        }
      } else if (dy < minPositiveDy) {
        minPositiveDy = dy;
        firstVisibleSurah = s;
        firstVisibleAyah = a;
      }
    });

    final chosenSurah = bestSurah ?? firstVisibleSurah ?? _translatedAyahs.first.surah;
    final chosenAyah = bestAyah ?? firstVisibleAyah ?? _translatedAyahs.first.ayah;

    widget.onVisibleAyahChanged?.call(chosenSurah, chosenAyah);
  }

  @override
  void didUpdateWidget(covariant MushafTerjemahReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ayahs != oldWidget.ayahs || widget.themeStr != oldWidget.themeStr) {
      _loadTranslations();
    } else if (widget.initialAyah != oldWidget.initialAyah || widget.initialSurah != oldWidget.initialSurah) {
      _scrollToInitialAyah();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadTranslations() async {
    if (widget.ayahs.isEmpty) return;
    setState(() => _loading = true);

    final lang = PreferencesService.instance.lang;
    final surahs = widget.ayahs.map((a) => a['surah'] as int).toSet().toList();

    for (final s in surahs) {
      await QuranCacheService.instance.fetchSurahTranslations(s, lang);
    }

    final List<AyahData> list = [];
    for (final a in widget.ayahs) {
      final s = a['surah'] as int;
      final ay = a['ayah'] as int;
      final key = '${s}_${ay}_$lang';
      
      final cached = QuranCacheService.instance.memCache[key];
      if (cached != null) {
        list.add(AyahData.fromMap(cached as Map<String, dynamic>));
      } else {
        final single = await QuranCacheService.instance.fetchAyah(s, ay, lang);
        if (single != null) list.add(single);
      }
    }

    if (mounted) {
      setState(() {
        _translatedAyahs = list;
        _loading = false;
      });
      _initAyahKeys();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pendingScrollSurah != null || _pendingScrollAyah != null) {
          _performScrollToAyah(_pendingScrollSurah, _pendingScrollAyah);
          _pendingScrollSurah = null;
          _pendingScrollAyah = null;
        } else {
          _scrollToInitialAyah();
        }
      });
    }
  }

  void _initAyahKeys() {
    _ayahKeys.clear();
    for (final a in _translatedAyahs) {
      _ayahKeys['${a.surah}:${a.ayah}'] = GlobalKey();
    }
  }

  void _scrollToInitialAyah() {
    if (widget.initialAyah == null || _translatedAyahs.isEmpty) return;
    final targetSurah = widget.initialSurah ?? _translatedAyahs.first.surah;
    _performScrollToAyah(targetSurah, widget.initialAyah);
  }

  void scrollToAyah(int? surah, int? ayah) {
    if (surah == null && ayah == null) return;
    if (_loading || _translatedAyahs.isEmpty) {
      _pendingScrollSurah = surah;
      _pendingScrollAyah = ayah;
      return;
    }
    _performScrollToAyah(surah, ayah);
  }

  void _performScrollToAyah(int? surah, int? ayah) {
    if (_translatedAyahs.isEmpty || !_scrollController.hasClients) return;
    final targetSurah = surah ?? _translatedAyahs.first.surah;
    final targetAyah = ayah ?? 1;
    final keyStr = '$targetSurah:$targetAyah';

    final targetIndex = _translatedAyahs.indexWhere((a) => a.surah == targetSurah && a.ayah == targetAyah);
    if (targetIndex != -1) {
      final key = _ayahKeys[keyStr];
      if (key?.currentContext != null) {
        Scrollable.ensureVisible(
          key!.currentContext!,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.44,
        );
      } else {
        // Estimasi offset akurat berdasarkan teks & komponen kartu masing-masing ayat sebelumnya
        double estimatedOffset = 0.0;
        for (int i = 0; i < targetIndex; i++) {
          final item = _translatedAyahs[i];
          final isFirst = i == 0 || _translatedAyahs[i - 1].surah != item.surah;
          double h = 50.0; // padding, margin, border
          if (isFirst) {
            h += 55.0; // header surah
            if (item.surah != 1 && item.surah != 9 && item.ayah == 1) {
              h += 60.0; // bismillah
            }
          }
          final arabLines = (item.arab.length / 32.0).clamp(1.0, 40.0);
          h += arabLines * 72.0;
          if (item.latin.isNotEmpty) {
            final latinLines = (item.latin.length / 42.0).clamp(1.0, 25.0);
            h += latinLines * 20.0 + 8.0;
          }
          if (item.tr.isNotEmpty) {
            final trLines = (item.tr.length / 42.0).clamp(1.0, 35.0);
            h += trLines * 24.0 + 8.0;
          }
          estimatedOffset += h;
        }

        final viewportDimension = _scrollController.position.hasViewportDimension
            ? _scrollController.position.viewportDimension
            : 600.0;
        final maxScroll = _scrollController.position.maxScrollExtent;
        final approxOffset = (estimatedOffset - viewportDimension * 0.40).clamp(0.0, maxScroll);
        _scrollController.jumpTo(approxOffset);

        void tryEnsureVisible([int attempts = 3]) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final postKey = _ayahKeys[keyStr];
            if (postKey?.currentContext != null) {
              Scrollable.ensureVisible(
                postKey!.currentContext!,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                alignment: 0.44,
              );
            } else if (attempts > 0 && _scrollController.hasClients) {
              tryEnsureVisible(attempts - 1);
            }
          });
        }

        tryEnsureVisible();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors(widget.themeStr);
    if (_loading) {
      return Container(
        color: tc.bg1,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final double arabSize = const {'S': 24.0, 'M': 28.0, 'L': 32.0, 'XL': 38.0, 'XXL': 44.0, 'XXXL': 52.0}[widget.fontSize] ?? 28.0;
    final translationSize = arabSize * 0.50;
    final latinSize = translationSize * 0.82;

    final isJuzMode = widget.sourceJuz != null;
    final lrSurah = isJuzMode ? null : PreferencesService.instance.lastReadSurah;
    final lrJuz = isJuzMode ? PreferencesService.instance.lastReadJuzEntry : null;
    final surahBookmarks = isJuzMode ? const <String>[] : PreferencesService.instance.bookmarksSurah;
    final juzBookmarks = isJuzMode
        ? PreferencesService.instance.bookmarksJuz.toSet()
        : const <String>{};

    return Container(
      color: tc.bg1,
      child: ListView.builder(
        controller: _scrollController,
        cacheExtent: 1200,
        padding: EdgeInsets.fromLTRB(12, MediaQuery.of(context).padding.top + 48, 12, 24),
        physics: const BouncingScrollPhysics(),
        itemCount: _translatedAyahs.length,
        itemBuilder: (context, idx) {
          final d = _translatedAyahs[idx];
          final key = '${d.surah}:${d.ayah}';
          final globalKey = _ayahKeys[key] ?? GlobalKey();
          
          final isFirstOfSurah = idx == 0 || _translatedAyahs[idx - 1].surah != d.surah;
          final surahName = QuranCacheService.instance.getSurahName(d.surah);
          final numAr = _arabicIndic(d.ayah);

          // Bismillah hanya tampil di baris terpisah di atas ayat 1,
          // sedangkan Bismillah yang menempel pada ayat dihapus agar tidak dobel.
          final split = _splitBismillah(d.arab, d.surah, d.ayah);
          final displayArab = (split['rest'] != null && split['rest']!.trim().isNotEmpty)
              ? split['rest']!.trim()
              : d.arab;
          final displayLatin = _stripBismillahLatin(d.latin, d.surah, d.ayah);
          final displayTr = _stripBismillahTranslation(d.tr, d.surah, d.ayah);

          final isBook = isJuzMode
              ? (juzBookmarks.isNotEmpty &&
                  juzBookmarks.contains('${QuranCacheService.instance.getJuzForAyah(d.surah, d.ayah)}:$key'))
              : surahBookmarks.contains(key);
          final isLast = isJuzMode
              ? (lrJuz != null &&
                  lrJuz.surah == d.surah &&
                  lrJuz.ayah == d.ayah &&
                  lrJuz.juz == QuranCacheService.instance.getJuzForAyah(d.surah, d.ayah))
              : (lrSurah != null &&
                  lrSurah.surah == d.surah &&
                  lrSurah.ayah == d.ayah);

          final Color cardBg = isLast
              ? (widget.themeStr == 'dark'
                  ? const Color(0xFF1E2E42)
                  : widget.themeStr == 'sepia'
                      ? const Color(0xFFE2EDF8)
                      : const Color(0xFFE8F1FB))
              : isBook
                  ? (widget.themeStr == 'dark'
                      ? const Color(0xFF2E2C1B)
                      : widget.themeStr == 'sepia'
                          ? const Color(0xFFF9F6DC)
                          : const Color(0xFFFFFDE7))
                  : tc.bg1;

          final Border cardBorder = isLast
              ? Border.all(color: const Color(0xFF2196F3), width: 1.5)
              : isBook
                  ? Border.all(color: const Color(0xFFFBC02D), width: 1.5)
                  : Border.all(color: tc.bd);

          return Column(
            key: globalKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isFirstOfSurah) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 30, height: 1, color: tc.bd),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          surahName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: tc.primary,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                      Container(width: 30, height: 1, color: tc.bd),
                    ],
                  ),
                ),
                if (d.surah != 1 && d.surah != 9 && d.ayah == 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'ScheherazadeNew',
                        fontSize: arabSize * 0.9,
                        color: tc.primary,
                        height: 1.8,
                      ),
                    ),
                  ),
              ],
              GestureDetector(
                onTap: () => widget.onAyahTap?.call(key),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: cardBorder,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isLast || isBook) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Icon(
                                isLast ? Icons.flag_rounded : Icons.bookmark_rounded,
                                size: 13,
                                color: isLast ? const Color(0xFF1976D2) : const Color(0xFFF57F17),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isLast ? 'Terakhir Dibaca' : 'Bookmark',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: isLast ? const Color(0xFF1976D2) : const Color(0xFFF57F17),
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                                width: (arabSize * 0.85).clamp(28.0, 44.0),
                                height: (arabSize * 0.85).clamp(28.0, 44.0),
                                margin: const EdgeInsets.only(right: 6, left: 4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.transparent,
                                  border: Border.all(
                                    color: tc.arabicColor.withValues(alpha: 0.65),
                                    width: 1.3,
                                  ),
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(2.5),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        numAr,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'ScheherazadeNew',
                                          fontSize: arabSize * 0.44,
                                          fontWeight: FontWeight.w700,
                                          color: tc.arabicColor,
                                          height: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ]),
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                        ),
                      ),
                      if (displayLatin.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          displayLatin,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontSize: latinSize,
                            color: tc.arabicColor,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Poppins',
                            height: 1.5,
                          ),
                        ),
                      ],
                      if (displayTr.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '"$displayTr"',
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontSize: translationSize,
                            color: tc.tx1,
                            fontFamily: 'Poppins',
                            height: 1.6,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}