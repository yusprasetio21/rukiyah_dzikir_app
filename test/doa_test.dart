import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukiyah_dzikir/data/doa_data.dart';
import 'package:rukiyah_dzikir/screens/doa_screen.dart';

void main() {
  group('Doa Data Validation', () {
    test('kDoaList contains valid prayers', () {
      expect(kDoaList.isNotEmpty, isTrue);
      expect(kDoaList.length, equals(141));

      final seenTitles = <String>{};
      for (final doa in kDoaList) {
        expect(doa.id, greaterThan(0));
        expect(doa.title.trim().isNotEmpty, isTrue);
        expect(doa.category.trim().isNotEmpty, isTrue);
        expect(kDoaCategories.contains(doa.category), isTrue);
        expect(doa.arabic.trim().isNotEmpty, isTrue);
        expect(doa.latin.trim().isNotEmpty, isTrue);
        expect(doa.translation.trim().isNotEmpty, isTrue);
        expect(doa.source.trim().isNotEmpty, isTrue);

        // Verify no duplicate titles
        expect(seenTitles.contains(doa.title), isFalse,
            reason: 'Duplicate title found: ${doa.title}');
        seenTitles.add(doa.title);
      }
    });

    test('Doa categories are properly defined', () {
      expect(kDoaCategories.contains('Semua'), isTrue);
      expect(kDoaCategories.contains('Pakaian & Penampilan'), isTrue);
      expect(kDoaCategories.contains('Rumah & Perjalanan'), isTrue);
      expect(kDoaCategories.contains('Tidur & Kamar Mandi'), isTrue);
      expect(kDoaCategories.contains('Makanan & Minuman'), isTrue);
      expect(kDoaCategories.contains('Bacaan Shalat'), isTrue);
      expect(kDoaCategories.contains('Dzikir Setelah Shalat'), isTrue);
      expect(kDoaCategories.contains('Shalat Sunnah & Jenazah'), isTrue);
      expect(kDoaCategories.contains('Haji & Umrah'), isTrue);
      expect(kDoaCategories.contains('Ibadah'), isTrue);
      expect(kDoaCategories.contains('Keadaan Alam'), isTrue);
      expect(kDoaCategories.contains('Muamalah & Emosi'), isTrue);
      expect(kDoaCategories.contains('Kesehatan & Kesulitan'), isTrue);
      expect(kDoaCategories.contains('Perlindungan'), isTrue);
      expect(kDoaCategories.contains('Keluarga & Rezeki'), isTrue);
      expect(kDoaCategories.contains('Doa Al-Qur\'an'), isTrue);
    });

    test('Prayer sections are properly present without duplicates', () {
      final titles = kDoaList.map((d) => d.title).toSet();
      // Shalat prayers
      expect(titles.contains('Takbiratul Ihram'), isTrue);
      expect(titles.contains('Doa Iftitah (Versi 1 - Wajjahtu / Allahu Akbar Kabira)'), isTrue);
      expect(titles.contains('Doa Iftitah (Versi 2 - Doa Pembersih Dosa)'), isTrue);
      expect(titles.contains('Doa Iftitah (Versi 3 - Pujian Keagungan)'), isTrue);
      expect(titles.contains('Doa Ruku\''), isTrue);
      expect(titles.contains('Doa I\'tidal (Bangun dari Ruku\')'), isTrue);
      expect(titles.contains('Doa Sujud'), isTrue);
      expect(titles.contains('Doa Duduk di Antara Dua Sujud'), isTrue);
      expect(titles.contains('Tasyahud (At-Tahiyyat)'), isTrue);
      expect(titles.contains('Shalawat Ibrahimiyyah (Tasyahud Akhir)'), isTrue);
      expect(titles.contains('Doa Perlindungan Sebelum Salam (4 Perkara)'), isTrue);
      // Dzikir setelah shalat
      expect(titles.contains('Istighfar & Doa Keselamatan Setelah Shalat'), isTrue);
      expect(titles.contains('Ayat Kursi Setelah Shalat Fardhu'), isTrue);
      // Shalat sunnah & jenazah
      expect(titles.contains('Doa Shalat Istikharah (Mohon Petunjuk Pilihan)'), isTrue);
      expect(titles.contains('Doa Qunut Witir'), isTrue);
      expect(titles.contains('Doa Shalat Jenazah - Untuk Jenazah Dewasa'), isTrue);
      expect(titles.contains('Doa Shalat Jenazah - Untuk Anak Kecil'), isTrue);
      // Harian sunnah
      expect(titles.contains('Doa Memakai Pakaian Baru'), isTrue);
      expect(titles.contains('Doa Ketika Bersin & Jawabannya'), isTrue);
      expect(titles.contains('Doa Memohon Dimudahkan Melunasi Hutang'), isTrue);
    });

    test('Quranic ayah marks are accompanied by Arabic digits', () {
      final arabicDigitPattern = RegExp(r'۝[\u0660-\u0669]+');
      final unnumberedAyahPattern = RegExp(r'۝[^\u0660-\u0669]');

      for (final doa in kDoaList) {
        if (doa.arabic.contains('۝')) {
          expect(arabicDigitPattern.hasMatch(doa.arabic), isTrue,
              reason: 'Ayah mark in ${doa.title} missing Arabic numerals');
          expect(unnumberedAyahPattern.hasMatch(doa.arabic), isFalse,
              reason: 'Ayah mark in ${doa.title} has unnumbered ۝');
        }
      }
    });
  });

  group('DoaScreen Widget Tests', () {
    testWidgets('DoaScreen renders top bar, categories, and prayer list',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DoaScreen(
            themeStr: 'light',
            fontSize: 'L',
            onThemeChange: (_) {},
            onFontChange: (_) {},
          ),
        ),
      );

      // Verify TopBar
      expect(find.text('Kumpulan Doa'), findsOneWidget);

      // Verify category chips
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Pakaian & Penampilan'), findsWidgets);

      // Verify first doa item title, arabic, latin, translation
      expect(find.text('Doa Memakai Pakaian'), findsOneWidget);
      expect(find.text('Artinya:'), findsWidgets);
    });

    testWidgets('DoaScreen search filter works for shalat and daily prayers',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DoaScreen(
            themeStr: 'light',
            fontSize: 'L',
            onThemeChange: (_) {},
            onFontChange: (_) {},
          ),
        ),
      );

      // Search for specific prayer
      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Istikharah');
      await tester.pumpAndSettle();

      // Should find Istikharah prayer
      expect(find.text('Doa Shalat Istikharah (Mohon Petunjuk Pilihan)'), findsOneWidget);
      expect(find.text('Doa Sebelum Tidur'), findsNothing);
    });
  });
}
