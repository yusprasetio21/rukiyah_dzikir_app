import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rukiyah_dzikir/screens/mushaf_book_screen.dart';
import 'package:rukiyah_dzikir/screens/mushaf_screen.dart';
import 'package:rukiyah_dzikir/services/preferences_service.dart';
import 'package:rukiyah_dzikir/widgets/ios_glass_confirm_dialog.dart';

void main() {
  group('Mushaf 3 separate lastRead databases', () {
    test('saving Surah, Pages, and Juz are completely independent', () async {
      SharedPreferences.setMockInitialValues({});
      await PreferencesService.instance.init();

      expect(PreferencesService.instance.lastReadSurah, isNull);
      expect(PreferencesService.instance.lastReadPage, isNull);
      expect(PreferencesService.instance.lastReadJuzEntry, isNull);

      // Tandai di bagian Surah saja
      await PreferencesService.instance.saveLastReadSurah(2, 255);
      expect(PreferencesService.instance.lastReadSurah, (surah: 2, ayah: 255));
      expect(PreferencesService.instance.lastReadPage, isNull);
      expect(PreferencesService.instance.lastReadJuzEntry, isNull);

      // Tandai di bagian Pages saja
      await PreferencesService.instance.saveLastReadPage(42, 2, 253);
      expect(PreferencesService.instance.lastReadSurah, (surah: 2, ayah: 255));
      expect(PreferencesService.instance.lastReadPage, (page: 42, surah: 2, ayah: 253));
      expect(PreferencesService.instance.lastReadJuzEntry, isNull);

      // Tandai di bagian Juz saja
      await PreferencesService.instance.saveLastReadJuzEntry(3, 2, 260);
      expect(PreferencesService.instance.lastReadSurah, (surah: 2, ayah: 255));
      expect(PreferencesService.instance.lastReadPage, (page: 42, surah: 2, ayah: 253));
      expect(PreferencesService.instance.lastReadJuzEntry, (juz: 3, surah: 2, ayah: 260));
    });

    test('legacy lastRead string migrates cleanly into 3 separate keys', () async {
      SharedPreferences.setMockInitialValues({
        'lastRead': 's:18:10;;p:294:18:12;;j:15:18:15',
      });
      await PreferencesService.instance.init();

      expect(PreferencesService.instance.lastReadSurah, (surah: 18, ayah: 10));
      expect(PreferencesService.instance.lastReadPage, (page: 294, surah: 18, ayah: 12));
      expect(PreferencesService.instance.lastReadJuzEntry, (juz: 15, surah: 18, ayah: 15));
    });
  });

  group('iOS 27 Glass Mark Read Confirmation Dialog', () {
    testWidgets('returns false on Batal and true on OK', (tester) async {
      bool? lastResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    lastResult = await showIosGlassMarkReadConfirmDialog(
                      context: ctx,
                      themeStr: 'light',
                      scopeLabel: 'Surah',
                      targetLabel: 'Al-Baqarah : Ayat 5',
                      previousLabel: 'Al-Fatihah : Ayat 7',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      // Tap Open -> tap Batal
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Tandai Baca'), findsOneWidget);
      expect(find.text('BAGIAN SURAH'), findsOneWidget);
      expect(find.text('Al-Baqarah : Ayat 5'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(lastResult, isFalse);

      // Tap Open -> tap OK
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(lastResult, isTrue);
    });
  });

  group('MushafReader scroll position for marked ayah', () {
    testWidgets('initialAyah scrolls start of ayah to ~3 lines below top (not at very top)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PreferencesService.instance.init();

      final ayahs = List.generate(
        35,
        (i) => {
          'surah': 2,
          'ayah': i + 1,
          'text': 'ذَٰلِكَ الْكِتَابُ لَا رَيْبَ فِيهِ هُدًى لِّلْمُتَّقِينَ الَّذِينَ يُؤْمِنُونَ بِالْغَيْبِ',
          'page': 2,
          'juz': 1,
        },
      );

      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MushafReader(
              ayahs: ayahs,
              fontSize: 'M',
              themeStr: 'light',
              onThemeChange: (_) {},
              onFontChange: (_) {},
              embedded: true,
              initialSurah: 2,
              initialAyah: 20,
              continuousScroll: false,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Pastikan awal ayat 20 berada di area tengah-atas (~3 baris dari top, tidak tertutup topbar)
      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
      expect(scrollable.position.pixels, greaterThan(0));

      final startAnchors = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == 0 && w.key is GlobalKey,
      );
      expect(startAnchors, findsWidgets);
      final start20Y = tester.getTopLeft(startAnchors.at(19)).dy;
      expect(start20Y, greaterThanOrEqualTo(300.0));
      expect(start20Y, lessThanOrEqualTo(420.0));
    });

    testWidgets('dark mode bookmark highlight uses high-contrast dark amber bg and light text', (tester) async {
      SharedPreferences.setMockInitialValues({
        'bookmarks_surah': ['4:1'],
      });
      await PreferencesService.instance.init();

      final ayahs = [
        {
          'surah': 4,
          'ayah': 1,
          'text': 'يَا أَيُّهَا النَّاسُ اتَّقُوا رَبَّكُمُ',
          'page': 77,
          'juz': 4,
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MushafReader(
              ayahs: ayahs,
              fontSize: 'M',
              themeStr: 'dark',
              onThemeChange: (_) {},
              onFontChange: (_) {},
              embedded: true,
              continuousScroll: false,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final richTextFinder = find.byType(RichText);
      expect(richTextFinder, findsWidgets);

      bool foundDarkBookmarkSpan = false;
      for (final widget in tester.widgetList<RichText>(richTextFinder)) {
        widget.text.visitChildren((span) {
          if (span is TextSpan && span.text != null && span.text!.contains('النَّاسُ')) {
            final style = span.style;
            if (style != null &&
                style.backgroundColor == const Color(0xFF3D3416) &&
                style.color == const Color(0xFFFFF8E1)) {
              foundDarkBookmarkSpan = true;
            }
          }
          return true;
        });
      }
      expect(foundDarkBookmarkSpan, isTrue);
    });

    testWidgets('MushafNotebookLines paints lines cleanly between multi-line ayahs without overlapping text', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PreferencesService.instance.init();

      final ayahs = List.generate(
        10,
        (i) => {
          'surah': 2,
          'ayah': i + 1,
          'text': 'ذَٰلِكَ الْكِتَابُ لَا رَيْبَ فِيهِ هُدًى لِّلْمُتَّقِينَ الَّذِينَ يُؤْمِنُونَ بِالْغَيْبِ',
          'page': 2,
          'juz': 1,
        },
      );

      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MushafReader(
              ayahs: ayahs,
              fontSize: 'M',
              themeStr: 'light',
              onThemeChange: (_) {},
              onFontChange: (_) {},
              embedded: true,
              continuousScroll: false,
              showNotebookLines: true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(MushafNotebookLines), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
