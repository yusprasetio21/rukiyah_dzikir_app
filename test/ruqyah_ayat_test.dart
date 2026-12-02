import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rukiyah_dzikir/data/app_data.dart';
import 'package:rukiyah_dzikir/screens/ayat_screen.dart';
import 'package:rukiyah_dzikir/services/preferences_service.dart';
import 'package:rukiyah_dzikir/services/quran_cache_service.dart';

void main() {
  testWidgets('Ruqyah displays Al-Fatihah ayah 1 as Basmalah, separates Al-Baqarah Bismillah, and uses 100% offline cache', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.init();

    final cache = QuranCacheService.instance.memCache;
    // Populate offline cache for all kRuqyah ayahs
    for (final item in kRuqyah) {
      final s = item['surah'] as int;
      final from = item['from'] as int;
      final to = item['to'] as int;
      for (int a = from; a <= to; a++) {
        cache['${s}_${a}_id.indonesian'] = {
          'surah': s,
          'ayah': a,
          'arab': 'آية $s:$a',
          'latin': 'Latin $s:$a',
          'tr': 'Terjemah $s:$a',
          'edition': 'id.indonesian',
        };
      }
    }

    // Override Al-Fatihah 1..7 & Al-Baqarah 1..5 with real Arabic texts
    final fatihahAyahs = [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      'الرَّحْمَٰنِ الرَّحِيمِ',
      'مَالِكِ يَوْمِ الدِّينِ',
      'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
      'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
      'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ',
    ];
    for (int i = 0; i < fatihahAyahs.length; i++) {
      final ayah = i + 1;
      cache['1_${ayah}_id.indonesian'] = {
        'surah': 1,
        'ayah': ayah,
        'arab': fatihahAyahs[i],
        'latin': 'Latin 1:$ayah',
        'tr': 'Terjemah 1:$ayah',
        'edition': 'id.indonesian',
      };
    }

    final baqarahAyahs = [
      'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ الٓمٓ',
      'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ',
      'ٱلَّذِينَ يُؤۡمِنُونَ بِٱلۡغَيۡبِ',
      'وَٱلَّذِينَ يُؤۡمِنُونَ بِمَآ أُنزِلَ إِلَيۡكَ',
      'أُوْلَٰٓئِكَ عَلَىٰ هُدٗى مِّن رَّبِّهِمۡ',
    ];
    for (int i = 0; i < baqarahAyahs.length; i++) {
      final ayah = i + 1;
      cache['2_${ayah}_id.indonesian'] = {
        'surah': 2,
        'ayah': ayah,
        'arab': baqarahAyahs[i],
        'latin': 'Latin 2:$ayah',
        'tr': 'Terjemah 2:$ayah',
        'edition': 'id.indonesian',
      };
    }

    expect(QuranCacheService.instance.getOfflineArab(1, 1), fatihahAyahs[0]);
    expect(QuranCacheService.instance.getCachedAyah(2, 1, 'id.indonesian')?.arab, baqarahAyahs[0]);

    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AyatScreen(
            themeStr: 'light',
            fontSize: 'M',
            onThemeChange: (_) {},
            onFontChange: (_) {},
          ),
        ),
      ),
    );

    await tester.pump();

    // Tidak ada loading spinner untuk Al-Fatihah karena dibaca sinkron dari cache offline
    expect(find.text('Al-Fatihah'), findsOneWidget);

    // Al-Fatihah ayat 1 adalah Basmalah
    final fatihahRichTexts = tester.widgetList<RichText>(find.byType(RichText)).toList();
    final fatihahCombined = fatihahRichTexts.map((r) => r.text.toPlainText()).join('\n');
    expect(fatihahCombined.contains('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'), isTrue);
    expect(fatihahCombined.contains('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'), isTrue);

    // Scroll turun ke Al-Baqarah 1–5
    await tester.scrollUntilVisible(
      find.text('Al-Baqarah 1–5'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();

    expect(find.text('Al-Baqarah 1–5'), findsOneWidget);

    // Al-Baqarah menampilkan Bismillah terpisah gaya Dzikir (بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ)
    // dengan penanda ayat ornate ﴿١﴾ dan ayat 1 Al-Baqarah hanya "الٓمٓ" (tidak menempel dengan Bismillah)
    final allRichTexts = tester.widgetList<RichText>(find.byType(RichText)).toList();
    final combined = allRichTexts.map((r) => r.text.toPlainText()).join('\n');
    expect(find.text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'), findsWidgets);
    expect(combined.contains('﴿١﴾'), isTrue);
    expect(combined.contains('الٓمٓ'), isTrue);
    expect(combined.contains('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ الٓمٓ'), isFalse);
  });
}
