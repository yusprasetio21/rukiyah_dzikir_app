import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rukiyah_dzikir/screens/dzikir_screen.dart';
import 'package:rukiyah_dzikir/services/preferences_service.dart';

void main() {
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
}
