import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rukiyah_dzikir/screens/dzikir_screen.dart';
import 'package:rukiyah_dzikir/services/preferences_service.dart';
import 'package:rukiyah_dzikir/services/quran_cache_service.dart';
import 'package:rukiyah_dzikir/widgets/common_topbar.dart';

void main() {
  testWidgets('Qibla icon in DzikirScreen topbar is enlarged without changing topbar size', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.init();

    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DzikirScreen(
            themeStr: 'dark',
            fontSize: 'M',
            onThemeChange: (_) {},
            onFontChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final qiblaIconFinder = find.byIcon(Icons.explore_outlined);
    expect(qiblaIconFinder, findsOneWidget);
    final qiblaIcon = tester.widget<Icon>(qiblaIconFinder);
    expect(qiblaIcon.size, 24.0);

    final qiblaBtnFinder = find.ancestor(
      of: qiblaIconFinder,
      matching: find.byType(IconButton),
    );
    final translateBtnFinder = find.ancestor(
      of: find.byIcon(Icons.translate),
      matching: find.byType(IconButton),
    );
    expect(tester.getSize(qiblaBtnFinder), tester.getSize(translateBtnFinder));

    final topBarSize = tester.getSize(find.byType(CommonTopBar));
    expect(topBarSize.width, 400.0);
    expect(topBarSize.height, 88.0);
  });

  testWidgets('After Prayer combines Taawudz & Bismillah in one Pembuka card and has flexible bottom scroll space', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.init();

    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DzikirScreen(
            themeStr: 'dark',
            fontSize: 'M',
            onThemeChange: (_) {},
            onFontChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap tab After Prayer
    await tester.tap(find.text('📿 After Prayer'));
    await tester.pumpAndSettle();

    // Ta'awudz & Bismillah digabung dalam 1 card Pembuka
    expect(find.text('Pembuka'), findsOneWidget);
    expect(find.textContaining('أَعُوذُ بِاللَّهِ'), findsOneWidget);
    expect(find.textContaining('بِسْمِ اللَّهِ الرَّحْمَٰنِ'), findsOneWidget);

    // Pastikan ListView memiliki padding bawah yang cukup luas agar card paling bawah
    // bisa discroll ke atas dengan fleksibel dan tidak tertutup bottom nav
    final listViews = tester.widgetList<ListView>(find.byType(ListView)).toList();
    expect(listViews, isNotEmpty);
    final activePadding = listViews.last.padding as EdgeInsets;
    expect(activePadding.bottom, greaterThanOrEqualTo(220.0));
  });

  testWidgets('After Prayer inserts 3 Qul automatically after Ayat Kursi before tasbih HR. Muslim 597', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.init();

    final lang = PreferencesService.instance.lang;
    void seedSurah(int surah, int to) {
      for (int a = 1; a <= to; a++) {
        QuranCacheService.instance.memCache['${surah}_${a}_$lang'] = {
          'surah': surah,
          'ayah': a,
          'arab': 'آية $surah:$a',
          'latin': '',
          'tr': 'Terjemah $surah:$a',
        };
      }
    }

    QuranCacheService.instance.memCache['2_255_$lang'] = {
      'surah': 2,
      'ayah': 255,
      'arab': 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ',
      'latin': '',
      'tr': 'Ayat Kursi',
    };
    seedSurah(112, 4);
    seedSurah(113, 5);
    seedSurah(114, 6);
    addTearDown(() => QuranCacheService.instance.memCache.clear());

    await tester.binding.setSurfaceSize(const Size(400, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DzikirScreen(
            themeStr: 'dark',
            fontSize: 'M',
            onThemeChange: (_) {},
            onFontChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('📿 After Prayer'));
    await tester.pumpAndSettle();

    final baftaList = find.byKey(const ValueKey('bafta'));
    expect(baftaList, findsOneWidget);

    Future<double> topYOf(Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        250.0,
        scrollable: find.descendant(
          of: baftaList,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getTopLeft(finder).dy;
    }

    final ayatKursiFinder = find.descendant(
      of: baftaList,
      matching: find.text("HR. An-Nasa'i (Al-Kubra 9848)"),
    );
    final ikhlasFinder = find.descendant(of: baftaList, matching: find.text('Al-Ikhlas'));
    final falaqFinder = find.descendant(of: baftaList, matching: find.text('Al-Falaq'));
    final nasFinder = find.descendant(of: baftaList, matching: find.text('An-Nas'));
    final subhanallahFinder = find.descendant(of: baftaList, matching: find.text('سُبْحَانَ اللَّهِ'));
    final alhamdulillahFinder = find.descendant(of: baftaList, matching: find.text('الْحَمْدُ لِلَّهِ'));
    final allahuAkbarFinder = find.descendant(of: baftaList, matching: find.text('اللَّهُ أَكْبَرُ'));
    final tahlilPenutupFinder = find.descendant(
      of: baftaList,
      matching: find.textContaining('لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ'),
    );

    final yKursi = await topYOf(ayatKursiFinder);
    final yIkhlas = await topYOf(ikhlasFinder);
    final yFalaq = await topYOf(falaqFinder);
    final yNas = await topYOf(nasFinder);
    final ySubhanallah = await topYOf(subhanallahFinder);
    final yAlhamdulillah = await topYOf(alhamdulillahFinder);
    final yAllahuAkbar = await topYOf(allahuAkbarFinder);
    final yTahlilPenutup = await topYOf(tahlilPenutupFinder);

    expect(find.descendant(of: baftaList, matching: find.text('HR. Abu Dawud 1523 & 5082; Tirmidzi 2903')), findsNWidgets(3));
    expect(find.descendant(of: baftaList, matching: find.text('×1 (×3 Subuh & Maghrib)')), findsNWidgets(3));

    expect(yKursi, lessThan(yIkhlas));
    expect(yIkhlas, lessThan(yFalaq));
    expect(yFalaq, lessThan(yNas));
    expect(yNas, lessThan(ySubhanallah));
    expect(ySubhanallah, lessThan(yAlhamdulillah));
    expect(yAlhamdulillah, lessThan(yAllahuAkbar));
    expect(yAllahuAkbar, lessThan(yTahlilPenutup));
  });
}
