import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rukiyah_dzikir/features/prayer_times/kemenag_prayer_service.dart';
import 'package:rukiyah_dzikir/features/prayer_times/prayer_calculator.dart';
import 'package:rukiyah_dzikir/features/prayer_times/prayer_reminder_service.dart';
import 'package:rukiyah_dzikir/features/prayer_times/prayer_settings.dart';
import 'package:rukiyah_dzikir/features/qibla/qibla_calculator.dart';
import 'package:rukiyah_dzikir/features/qibla_prayer/qibla_prayer_screen.dart';
import 'package:rukiyah_dzikir/screens/dzikir_screen.dart';
import 'package:rukiyah_dzikir/services/preferences_service.dart';
import 'package:rukiyah_dzikir/shared/location/location_service.dart';

void main() {
  group('QiblaCalculator', () {
    test('calculates bearing and distance from Bogor accurately', () {
      const lat = -6.5971;
      const lng = 106.8060;
      final bearing = QiblaCalculator.calculateBearing(lat, lng);
      final distance = QiblaCalculator.distanceToKaabaKm(lat, lng);

      expect(bearing, inInclusiveRange(294.0, 296.5));
      expect(QiblaCalculator.cardinalDirectionId(bearing), 'Barat Laut');
      expect(distance, inInclusiveRange(7800.0, 8150.0));
    });

    test('calculates bearing from London accurately', () {
      final bearing = QiblaCalculator.calculateBearing(51.5074, -0.1278);
      expect(bearing, inInclusiveRange(117.0, 121.0));
      expect(QiblaCalculator.cardinalDirectionId(bearing), 'Tenggara');
    });
  });

  group('PrayerCalculator', () {
    test('produces chronological schedule and finds next prayer', () {
      final date = DateTime(2026, 11, 27);
      const settings = PrayerSettings(method: PrayerMethod.kemenag);

      final today = PrayerCalculator.calculate(
        lat: -6.5971,
        lng: 106.8060,
        date: date,
        settings: settings,
        timezoneHours: 7.0,
      );
      final tomorrow = PrayerCalculator.calculate(
        lat: -6.5971,
        lng: 106.8060,
        date: date.add(const Duration(days: 1)),
        settings: settings,
        timezoneHours: 7.0,
      );

      expect(today.isFromKemenagApi, isFalse);
      expect(today.subuh.isBefore(today.terbit), isTrue);
      expect(today.terbit.isBefore(today.dzuhur), isTrue);
      expect(today.dzuhur.isBefore(today.ashar), isTrue);
      expect(today.ashar.isBefore(today.maghrib), isTrue);
      expect(today.maghrib.isBefore(today.isya), isTrue);

      final midMorning = DateTime(2026, 11, 27, 10, 0);
      final nextDaytime = PrayerCalculator.nextPrayer(
        now: midMorning,
        today: today,
        tomorrow: tomorrow,
      );
      expect(nextDaytime.key, 'dzuhur');
      expect(nextDaytime.label, 'Dzuhur');
      expect(nextDaytime.remaining.isNegative, isFalse);

      final lateNight = DateTime(2026, 11, 27, 23, 0);
      final nextAfterIsya = PrayerCalculator.nextPrayer(
        now: lateNight,
        today: today,
        tomorrow: tomorrow,
      );
      expect(nextAfterIsya.key, 'subuh');
      expect(nextAfterIsya.targetTime, tomorrow.subuh);

      final yesterday = PrayerCalculator.calculate(
        lat: -6.5971,
        lng: 106.8060,
        date: date.subtract(const Duration(days: 1)),
        settings: settings,
        timezoneHours: 7.0,
      );
      final maghribNow = today.maghrib.add(const Duration(minutes: 20));
      final currentAtMaghrib = PrayerCalculator.currentPrayer(
        now: maghribNow,
        yesterday: yesterday,
        today: today,
        tomorrow: tomorrow,
      );
      expect(currentAtMaghrib.key, 'maghrib');
      expect(currentAtMaghrib.label, 'Maghrib');
      expect(currentAtMaghrib.elapsed.inMinutes, 20);
      expect(currentAtMaghrib.nextBoundaryLabel, 'Isya');

      const maghribRule = PrayerReminderRule(
        id: 'maghrib',
        label: 'Maghrib',
        enabled: true,
        minutesBefore: 5,
      );
      expect(
        maghribRule.buildAlertBody(),
        '5 menit lagi waktu salat Maghrib, yuk bersiap',
      );

      // Saat dini hari (00:42), Isya aktif dan jika ditambah Shalat Malam (02:00)
      // batas waktu Isya & waktu berikutnya otomatis mengarah ke Shalat Malam.
      final afterMidnight = DateTime(2026, 11, 27, 0, 42);
      final isyaNoTahajud = PrayerCalculator.currentPrayer(
        now: afterMidnight,
        yesterday: yesterday,
        today: today,
        tomorrow: tomorrow,
      );
      expect(isyaNoTahajud.key, 'isya');
      expect(isyaNoTahajud.nextBoundaryLabel, 'Subuh');

      const tahajud = [
        CustomPrayerEntry(
          id: 'tahajud_1',
          label: 'Shalat Malam',
          hour: 2,
          minute: 0,
        ),
      ];
      final isyaWithTahajud = PrayerCalculator.currentPrayer(
        now: afterMidnight,
        yesterday: yesterday,
        today: today,
        tomorrow: tomorrow,
        customPrayers: tahajud,
      );
      expect(isyaWithTahajud.key, 'isya');
      expect(isyaWithTahajud.nextBoundaryLabel, 'Shalat Malam');
      expect(isyaWithTahajud.isCustomNextBoundary, isTrue);

      final nextWithTahajud = PrayerCalculator.nextPrayer(
        now: afterMidnight,
        today: today,
        tomorrow: tomorrow,
        customPrayers: tahajud,
      );
      expect(nextWithTahajud.label, 'Shalat Malam');
      expect(nextWithTahajud.targetTime.hour, 2);
      expect(nextWithTahajud.targetTime.minute, 0);
    });
  });

  group('KemenagPrayerService offline cache', () {
    test('reads cached monthly Kemenag schedule 100% offline', () async {
      final monthPayload = {
        'id': 1204,
        'lokasi': 'KAB. BOGOR',
        'daerah': 'JAWA BARAT',
        'jadwal': [
          {
            'tanggal': 'Jumat, 27/11/2026',
            'imsak': '03:55',
            'subuh': '04:05',
            'terbit': '05:23',
            'dhuha': '05:52',
            'dzuhur': '11:44',
            'ashar': '15:08',
            'maghrib': '17:57',
            'isya': '19:12',
            'date': '2026-11-27',
          },
        ],
      };

      SharedPreferences.setMockInitialValues({
        KemenagPrayerService.instance.monthCacheKey('1204', 2026, 11):
            json.encode(monthPayload),
      });

      const location = UserLocation(
        lat: -6.5971,
        lng: 106.8060,
        label: 'Kab. Bogor, Jawa Barat',
        countryCode: 'ID',
        kemenagCityId: '1204',
        kemenagCityName: 'KAB. BOGOR',
      );

      final schedule = await KemenagPrayerService.instance.getDailySchedule(
        location: location,
        date: DateTime(2026, 11, 27),
        settings: const PrayerSettings(),
      );

      expect(schedule.isFromKemenagApi, isTrue);
      expect(schedule.effectiveImsak.hour, 3);
      expect(schedule.effectiveImsak.minute, 55);
      expect(schedule.subuh.hour, 4);
      expect(schedule.subuh.minute, 5);
      expect(schedule.effectiveDhuha.hour, 5);
      expect(schedule.effectiveDhuha.minute, 52);
      expect(schedule.maghrib.hour, 17);
      expect(schedule.maghrib.minute, 57);
      expect(schedule.sourceLabel, contains('Kemenag'));

      final ramadhan = await KemenagPrayerService.instance.getRamadhanImsakiyah(
        location: location,
        settings: const PrayerSettings(),
        hijriYear: 1448,
      );
      expect(ramadhan.length, 30);
      expect(ramadhan.first.ramadhanDay, 1);
    });

    test('falls back to local calculator when outside Indonesia', () async {
      SharedPreferences.setMockInitialValues({});
      const london = UserLocation(
        lat: 51.5074,
        lng: -0.1278,
        label: 'London, UK',
        countryCode: 'GB',
      );

      final schedule = await KemenagPrayerService.instance.getDailySchedule(
        location: london,
        date: DateTime(2026, 11, 27),
        settings: const PrayerSettings(method: PrayerMethod.mwl),
      );

      expect(schedule.isFromKemenagApi, isFalse);
      expect(schedule.sourceLabel, contains('MWL'));
    });
  });

  group('QiblaPrayerScreen UI & Dzikir integration', () {
    testWidgets('renders compact 124dp compass, current prayer hero card, next countdown card, timer buttons, and custom prayer button',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'qibla_user_location_v1': json.encode(const UserLocation(
          lat: -6.5971,
          lng: 106.8060,
          label: 'Kab. Bogor, Jawa Barat',
          countryCode: 'ID',
          kemenagCityId: '1204',
          kemenagCityName: 'KAB. BOGOR',
        ).toMap()),
      });

      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: QiblaPrayerScreen(
            themeStr: 'dark',
            enableSensors: false,
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Arah Kiblat'), findsOneWidget);
      expect(find.text('Jadwal Salat'), findsOneWidget);
      expect(find.text('WAKTU SAAT INI'), findsOneWidget);
      expect(find.text('Berikutnya'), findsWidgets);
      expect(find.text('True North'), findsOneWidget);
      expect(find.text('Subuh'), findsOneWidget);
      expect(find.text('Isya'), findsOneWidget);
      expect(find.text('Timer'), findsNWidgets(5));
      expect(find.text('Imsakiyah & Puasa'), findsOneWidget);
      expect(find.text('Timer Imsak'), findsOneWidget);
      expect(find.text('Jadwal Ramadhan'), findsOneWidget);
      expect(find.text('Tambah Waktu Salat (Malam, Dhuha, dll)'), findsOneWidget);
      expect(find.textContaining('295.'), findsOneWidget);

      final compassBoxes = tester
          .widgetList<SizedBox>(find.byType(SizedBox))
          .where((b) => b.width == 124 && b.height == 124);
      expect(compassBoxes, isNotEmpty);

      // Tap tombol Timer pada Subuh -> masuk ke halaman Timer dengan tombol Back, pilihan sound & getar
      await tester.tap(find.text('Timer').first);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Pilihan Suara / Sound'), findsOneWidget);
      expect(find.text("Ta'awwudz"), findsOneWidget);
      expect(find.text('Adzan Makkah'), findsOneWidget);
      expect(find.text('Adzan Madinah'), findsOneWidget);
      expect(find.text('Adzan Lebanon (Abd Alrazaq)'), findsOneWidget);
      expect(find.text('Pilih Sound Sendiri'), findsOneWidget);
      expect(find.text('Pengaturan Getar HP (Bisa >1× agar Berbeda)'), findsOneWidget);
      expect(find.text('3x'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // Tap tombol setting jadwal di top bar -> masuk ke halaman Setting dengan tombol Back
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan Jadwal & Kiblat'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });

    testWidgets('Dzikir topbar compass button navigates to QiblaPrayerScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PreferencesService.instance.init();

      await tester.binding.setSurfaceSize(const Size(412, 915));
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
      await tester.pump(const Duration(milliseconds: 100));

      final compassBtn = find.byIcon(Icons.explore_outlined);
      expect(compassBtn, findsOneWidget);
      await tester.tap(compassBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(QiblaPrayerScreen), findsOneWidget);
    });
  });
}
