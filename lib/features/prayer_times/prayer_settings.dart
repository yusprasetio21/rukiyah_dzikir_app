// lib/features/prayer_times/prayer_settings.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

enum PrayerMethod {
  kemenag,
  mwl,
  isna,
  egypt,
  ummAlQura,
}

enum AsrMadhab {
  shafi,
  hanafi,
}

extension PrayerMethodMeta on PrayerMethod {
  String get label {
    switch (this) {
      case PrayerMethod.kemenag:
        return 'Kemenag RI (20° / 18°)';
      case PrayerMethod.mwl:
        return 'Muslim World League (18° / 17°)';
      case PrayerMethod.isna:
        return 'ISNA (15° / 15°)';
      case PrayerMethod.egypt:
        return 'Egyptian General Authority (19.5° / 17.5°)';
      case PrayerMethod.ummAlQura:
        return 'Umm al-Qura (18.5° / 90m)';
    }
  }

  String get shortName {
    switch (this) {
      case PrayerMethod.kemenag:
        return 'Kemenag RI';
      case PrayerMethod.mwl:
        return 'MWL';
      case PrayerMethod.isna:
        return 'ISNA';
      case PrayerMethod.egypt:
        return 'Egyptian';
      case PrayerMethod.ummAlQura:
        return 'Umm al-Qura';
    }
  }
}

class PrayerSettings {
  final PrayerMethod method;
  final AsrMadhab madhab;
  final bool preferKemenagApi;
  final int subuhOffset;
  final int dzuhurOffset;
  final int asharOffset;
  final int maghribOffset;
  final int isyaOffset;

  const PrayerSettings({
    this.method = PrayerMethod.kemenag,
    this.madhab = AsrMadhab.shafi,
    this.preferKemenagApi = true,
    this.subuhOffset = 0,
    this.dzuhurOffset = 0,
    this.asharOffset = 0,
    this.maghribOffset = 0,
    this.isyaOffset = 0,
  });

  static const String _kSettingsKey = 'prayer_settings_v1';

  PrayerSettings copyWith({
    PrayerMethod? method,
    AsrMadhab? madhab,
    bool? preferKemenagApi,
    int? subuhOffset,
    int? dzuhurOffset,
    int? asharOffset,
    int? maghribOffset,
    int? isyaOffset,
  }) =>
      PrayerSettings(
        method: method ?? this.method,
        madhab: madhab ?? this.madhab,
        preferKemenagApi: preferKemenagApi ?? this.preferKemenagApi,
        subuhOffset: subuhOffset ?? this.subuhOffset,
        dzuhurOffset: dzuhurOffset ?? this.dzuhurOffset,
        asharOffset: asharOffset ?? this.asharOffset,
        maghribOffset: maghribOffset ?? this.maghribOffset,
        isyaOffset: isyaOffset ?? this.isyaOffset,
      );

  Map<String, dynamic> toMap() => {
        'method': method.name,
        'madhab': madhab.name,
        'preferKemenagApi': preferKemenagApi,
        'subuhOffset': subuhOffset,
        'dzuhurOffset': dzuhurOffset,
        'asharOffset': asharOffset,
        'maghribOffset': maghribOffset,
        'isyaOffset': isyaOffset,
      };

  factory PrayerSettings.fromMap(Map<String, dynamic> m) => PrayerSettings(
        method: PrayerMethod.values.firstWhere(
          (e) => e.name == m['method'],
          orElse: () => PrayerMethod.kemenag,
        ),
        madhab: AsrMadhab.values.firstWhere(
          (e) => e.name == m['madhab'],
          orElse: () => AsrMadhab.shafi,
        ),
        preferKemenagApi: m['preferKemenagApi'] as bool? ?? true,
        subuhOffset: (m['subuhOffset'] as num?)?.toInt() ?? 0,
        dzuhurOffset: (m['dzuhurOffset'] as num?)?.toInt() ?? 0,
        asharOffset: (m['asharOffset'] as num?)?.toInt() ?? 0,
        maghribOffset: (m['maghribOffset'] as num?)?.toInt() ?? 0,
        isyaOffset: (m['isyaOffset'] as num?)?.toInt() ?? 0,
      );

  static Future<PrayerSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettingsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        return PrayerSettings.fromMap(json.decode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return const PrayerSettings();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettingsKey, json.encode(toMap()));
  }
}
