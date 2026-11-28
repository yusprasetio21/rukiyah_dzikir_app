// lib/features/prayer_times/prayer_reminder_service.dart
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'prayer_calculator.dart';

enum ReminderAlertMode {
  notifAndVibrate,
  vibrateOnly,
  notifOnly,
}

extension ReminderAlertModeMeta on ReminderAlertMode {
  String get label {
    switch (this) {
      case ReminderAlertMode.notifAndVibrate:
        return 'Notif + Getar';
      case ReminderAlertMode.vibrateOnly:
        return 'Getar Saja';
      case ReminderAlertMode.notifOnly:
        return 'Notif Saja';
    }
  }
}

class PrayerReminderRule {
  final String id;
  final String label;
  final bool enabled;
  final int minutesBefore;
  final ReminderAlertMode alertMode;
  final bool isCustom;
  final int? hour;
  final int? minute;
  final String? presetKey;

  const PrayerReminderRule({
    required this.id,
    required this.label,
    required this.enabled,
    required this.minutesBefore,
    this.alertMode = ReminderAlertMode.notifAndVibrate,
    this.isCustom = false,
    this.hour,
    this.minute,
    this.presetKey,
  });

  PrayerReminderRule copyWith({
    String? id,
    String? label,
    bool? enabled,
    int? minutesBefore,
    ReminderAlertMode? alertMode,
    bool? isCustom,
    int? hour,
    int? minute,
    String? presetKey,
  }) =>
      PrayerReminderRule(
        id: id ?? this.id,
        label: label ?? this.label,
        enabled: enabled ?? this.enabled,
        minutesBefore: minutesBefore ?? this.minutesBefore,
        alertMode: alertMode ?? this.alertMode,
        isCustom: isCustom ?? this.isCustom,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        presetKey: presetKey ?? this.presetKey,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'enabled': enabled,
        'minutesBefore': minutesBefore,
        'alertMode': alertMode.name,
        'isCustom': isCustom,
        'hour': hour,
        'minute': minute,
        'presetKey': presetKey,
      };

  factory PrayerReminderRule.fromMap(Map<String, dynamic> m) =>
      PrayerReminderRule(
        id: (m['id'] ?? '').toString(),
        label: (m['label'] ?? '').toString(),
        enabled: m['enabled'] as bool? ?? false,
        minutesBefore: (m['minutesBefore'] as num?)?.toInt() ?? 5,
        alertMode: ReminderAlertMode.values.firstWhere(
          (e) => e.name == m['alertMode'],
          orElse: () => ReminderAlertMode.notifAndVibrate,
        ),
        isCustom: m['isCustom'] as bool? ?? false,
        hour: (m['hour'] as num?)?.toInt(),
        minute: (m['minute'] as num?)?.toInt(),
        presetKey: m['presetKey'] as String?,
      );

  String get formattedCustomTime {
    final h = (hour ?? 0).toString().padLeft(2, '0');
    final m = (minute ?? 0).toString().padLeft(2, '0');
    return '$h:$m';
  }

  String buildAlertBody() {
    final cleanName = label.toLowerCase().startsWith('salat') ||
            label.toLowerCase().startsWith('shalat')
        ? label
        : 'salat $label';
    if (minutesBefore > 0) {
      return '$minutesBefore menit lagi waktu $cleanName, yuk bersiap';
    }
    return 'Waktu $cleanName telah tiba, yuk bersiap';
  }
}

class PrayerReminderService {
  PrayerReminderService._();
  static final instance = PrayerReminderService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.rukiyah_dzikir/prayer_alarms');

  static const String _kStorageKey = 'prayer_reminders_v1';

  static const List<PrayerReminderRule> defaultFardhuRules = [
    PrayerReminderRule(
      id: 'subuh',
      label: 'Subuh',
      enabled: false,
      minutesBefore: 5,
    ),
    PrayerReminderRule(
      id: 'dzuhur',
      label: 'Dzuhur',
      enabled: false,
      minutesBefore: 5,
    ),
    PrayerReminderRule(
      id: 'ashar',
      label: 'Ashar',
      enabled: false,
      minutesBefore: 5,
    ),
    PrayerReminderRule(
      id: 'maghrib',
      label: 'Maghrib',
      enabled: false,
      minutesBefore: 5,
    ),
    PrayerReminderRule(
      id: 'isya',
      label: 'Isya',
      enabled: false,
      minutesBefore: 5,
    ),
  ];

  Future<List<PrayerReminderRule>> loadRules() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kStorageKey);
    if (raw == null || raw.isEmpty) {
      return List<PrayerReminderRule>.from(defaultFardhuRules);
    }

    try {
      final decoded = json.decode(raw) as List<dynamic>;
      final parsed = decoded
          .whereType<Map<String, dynamic>>()
          .map(PrayerReminderRule.fromMap)
          .where((r) => r.id.isNotEmpty)
          .toList();

      final byId = <String, PrayerReminderRule>{
        for (final r in parsed) r.id: r,
      };
      final merged = <PrayerReminderRule>[
        for (final def in defaultFardhuRules) byId[def.id] ?? def,
        ...parsed.where((r) => r.isCustom),
      ];
      return merged;
    } catch (_) {
      return List<PrayerReminderRule>.from(defaultFardhuRules);
    }
  }

  Future<void> saveRules(List<PrayerReminderRule> rules) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kStorageKey,
      json.encode(rules.map((r) => r.toMap()).toList()),
    );
  }

  /// Mengonversi aturan pengingat + jadwal hari ini & besok menjadi daftar alarm
  /// mendatang, lalu menyinkronkannya ke AlarmManager Android.
  Future<void> syncAlarms({
    required List<PrayerReminderRule> rules,
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final payloads = <Map<String, dynamic>>[];

    for (final rule in rules) {
      if (!rule.enabled) continue;

      for (final dayIndex in [0, 1]) {
        final schedule = dayIndex == 0 ? today : tomorrow;
        final prayerTime = _resolveTimeForRule(rule, schedule);
        if (prayerTime == null) continue;

        final triggerTime =
            prayerTime.subtract(Duration(minutes: rule.minutesBefore));
        if (!triggerTime.isAfter(now)) continue;

        final hm =
            '${prayerTime.hour.toString().padLeft(2, '0')}:${prayerTime.minute.toString().padLeft(2, '0')}';

        payloads.add({
          'id': '${rule.id}_d$dayIndex',
          'ruleId': rule.id,
          'prayerName': rule.label,
          'title': 'Pengingat ${rule.label}',
          'body': rule.buildAlertBody(),
          'prayerTimeText': hm,
          'alertMode': rule.alertMode.name,
          'triggerAtMillis': triggerTime.millisecondsSinceEpoch,
        });
      }
    }

    try {
      await _channel.invokeMethod('syncAlarms', {'alarms': payloads});
    } on MissingPluginException {
      // Aman diabaikan saat running di unit/widget test atau non-Android
    } catch (_) {}
  }

  Future<bool> requestNotificationPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      return res ?? true;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> canScheduleExactAlarms() async {
    try {
      final res = await _channel.invokeMethod<bool>('canScheduleExactAlarms');
      return res ?? true;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } on MissingPluginException {
      // Ignore in tests
    } catch (_) {}
  }

  Future<void> triggerNativeTestPopup({
    required String prayerName,
    required String body,
    required String prayerTimeText,
    ReminderAlertMode alertMode = ReminderAlertMode.notifAndVibrate,
    int delaySeconds = 0,
  }) async {
    try {
      await _channel.invokeMethod('triggerTestPopup', {
        'prayerName': prayerName,
        'title': 'Pengingat $prayerName',
        'body': body,
        'prayerTimeText': prayerTimeText,
        'alertMode': alertMode.name,
        'delaySeconds': delaySeconds,
      });
    } on MissingPluginException {
      // Ignore in tests
    } catch (_) {}
  }

  DateTime? _resolveTimeForRule(
    PrayerReminderRule rule,
    DailyPrayerSchedule schedule,
  ) {
    if (!rule.isCustom) {
      switch (rule.id) {
        case 'subuh':
          return schedule.subuh;
        case 'dzuhur':
          return schedule.dzuhur;
        case 'ashar':
          return schedule.ashar;
        case 'maghrib':
          return schedule.maghrib;
        case 'isya':
          return schedule.isya;
      }
    }
    if (rule.hour == null || rule.minute == null) return null;
    return DateTime(
      schedule.date.year,
      schedule.date.month,
      schedule.date.day,
      rule.hour!,
      rule.minute!,
    );
  }
}
