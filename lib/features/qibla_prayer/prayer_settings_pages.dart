// lib/features/qibla_prayer/prayer_settings_pages.dart
import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../shared/location/location_service.dart';
import '../prayer_times/kemenag_prayer_service.dart';
import '../prayer_times/prayer_calculator.dart';
import '../prayer_times/prayer_reminder_service.dart';
import '../prayer_times/prayer_settings.dart';

// ============================================================
// 1. HALAMAN PENGATURAN TIMER, SOUND & GETAR PENGINGAT SALAT
// ============================================================
class PrayerReminderSettingsPage extends StatefulWidget {
  final ThemeColors tc;
  final PrayerReminderRule rule;
  final String scheduledTimeText;
  final Future<void> Function(PrayerReminderRule updated) onSave;
  final Future<void> Function()? onDelete;
  final void Function(String title, String body, String timeText)?
      onPreviewInAppPopup;

  const PrayerReminderSettingsPage({
    super.key,
    required this.tc,
    required this.rule,
    required this.scheduledTimeText,
    required this.onSave,
    this.onDelete,
    this.onPreviewInAppPopup,
  });

  @override
  State<PrayerReminderSettingsPage> createState() =>
      _PrayerReminderSettingsPageState();
}

class _PrayerReminderSettingsPageState
    extends State<PrayerReminderSettingsPage> {
  late bool _enabled;
  late int _minutesBefore;
  late ReminderAlertMode _alertMode;
  late ReminderSoundType _soundType;
  String? _customSoundUri;
  String? _customSoundName;
  late int _vibrateCount;
  late int _vibrateDurationSec;
  late TimeOfDay _customTime;
  late TextEditingController _minCtrl;
  bool _saving = false;

  ThemeColors get tc => widget.tc;

  @override
  void initState() {
    super.initState();
    final r = widget.rule;
    _enabled = r.enabled;
    _minutesBefore = r.minutesBefore;
    _alertMode = r.alertMode;
    _soundType = r.soundType;
    _customSoundUri = r.customSoundUri;
    _customSoundName = r.customSoundName;
    _vibrateCount = r.vibrateCount;
    _vibrateDurationSec = r.vibrateDurationSec;

    final parts = widget.scheduledTimeText.split(':');
    final h = r.hour ?? (parts.isNotEmpty ? int.tryParse(parts[0]) ?? 5 : 5);
    final m = r.minute ?? (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
    _customTime = TimeOfDay(hour: h, minute: m);
    _minCtrl = TextEditingController(text: '$_minutesBefore');
  }

  @override
  void dispose() {
    PrayerReminderService.instance.stopSoundPreview();
    _minCtrl.dispose();
    super.dispose();
  }

  PrayerReminderRule get _draftRule => widget.rule.copyWith(
        enabled: _enabled,
        minutesBefore: _minutesBefore,
        alertMode: _alertMode,
        soundType: _soundType,
        customSoundUri: _customSoundUri,
        customSoundName: _customSoundName,
        vibrateCount: _vibrateCount,
        vibrateDurationSec: _vibrateDurationSec,
        hour: _customTime.hour,
        minute: _customTime.minute,
      );

  @override
  Widget build(BuildContext context) {
    final preview = _draftRule;
    final timeStr =
        widget.rule.isCustom ? preview.formattedCustomTime : widget.scheduledTimeText;

    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Text(
          'Timer ${widget.rule.label} · $timeStr',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          if (widget.rule.isCustom && widget.onDelete != null)
            IconButton(
              tooltip: 'Hapus waktu salat ini',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final navigator = Navigator.of(context);
                await widget.onDelete!();
                if (mounted) navigator.pop();
              },
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionCard(
                tc: tc,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: tc.primary,
                  title: Text(
                    'Aktifkan Pengingat Pop-up',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: tc.tx1,
                    ),
                  ),
                  subtitle: Text(
                    'Pop-up tetap muncul walau aplikasi ditutup atau layar HP terkunci.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      color: tc.tx3,
                    ),
                  ),
                  value: _enabled,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
              ),
              if (widget.rule.isCustom) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _customTime,
                    );
                    if (picked != null) setState(() => _customTime = picked);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: _sectionCard(
                    tc: tc,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jam Waktu Salat',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            color: tc.tx1,
                          ),
                        ),
                        Text(
                          preview.formattedCustomTime,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            color: tc.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _MinutesBeforeSelector(
                tc: tc,
                minutesBefore: _minutesBefore,
                controller: _minCtrl,
                onChanged: (val) => setState(() => _minutesBefore = val),
              ),
              const SizedBox(height: 14),
              _AlertModeSelector(
                tc: tc,
                selected: _alertMode,
                onChanged: (m) => setState(() => _alertMode = m),
              ),
              if (_alertMode != ReminderAlertMode.notifOnly) ...[
                const SizedBox(height: 14),
                _VibrationSettingsCard(
                  tc: tc,
                  vibrateCount: _vibrateCount,
                  vibrateDurationSec: _vibrateDurationSec,
                  onCountChanged: (c) => setState(() => _vibrateCount = c),
                  onDurationChanged: (d) =>
                      setState(() => _vibrateDurationSec = d),
                ),
              ],
              if (_alertMode != ReminderAlertMode.vibrateOnly) ...[
                const SizedBox(height: 14),
                _SoundSelectorCard(
                  tc: tc,
                  soundType: _soundType,
                  customSoundName: _customSoundName,
                  customSoundUri: _customSoundUri,
                  onSoundChanged: (type, uri, name) => setState(() {
                    _soundType = type;
                    if (uri != null) _customSoundUri = uri;
                    if (name != null) _customSoundName = name;
                  }),
                ),
              ],
              const SizedBox(height: 14),
              _sectionCard(
                tc: tc,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pratinjau Pop-up (${_alertMode.label})',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: tc.tx3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview.buildAlertBody(),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: tc.tx1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              widget.onPreviewInAppPopup?.call(
                                'Pengingat ${widget.rule.label}',
                                preview.buildAlertBody(),
                                timeStr,
                              );
                              PrayerReminderService.instance
                                  .triggerNativeTestPopup(
                                prayerName: widget.rule.label,
                                body: preview.buildAlertBody(),
                                prayerTimeText: timeStr,
                                alertMode: _alertMode,
                                soundType: _soundType,
                                customSoundUri: _customSoundUri,
                                vibrateCount: _vibrateCount,
                                vibrateDurationSec: _vibrateDurationSec,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tc.primary,
                              side: BorderSide(
                                  color: tc.primary.withValues(alpha: 0.45)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.play_circle_outline, size: 17),
                            label: const Text(
                              'Uji Sekarang',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await PrayerReminderService.instance
                                  .requestNotificationPermission();
                              await PrayerReminderService.instance
                                  .triggerNativeTestPopup(
                                prayerName: widget.rule.label,
                                body: preview.buildAlertBody(),
                                prayerTimeText: timeStr,
                                alertMode: _alertMode,
                                soundType: _soundType,
                                customSoundUri: _customSoundUri,
                                vibrateCount: _vibrateCount,
                                vibrateDurationSec: _vibrateDurationSec,
                                delaySeconds: 5,
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Uji dijadwalkan 5 detik lagi. Coba tutup app / kunci layar.'),
                                    duration: Duration(seconds: 3),
                                  ),
                                );
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tc.primary,
                              side: BorderSide(
                                  color: tc.primary.withValues(alpha: 0.45)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.timer_outlined, size: 17),
                            label: const Text(
                              'Uji 5dtk (Tutup)',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tc.primaryBg,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _saving
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      setState(() => _saving = true);
                      if (_enabled) {
                        await PrayerReminderService.instance
                            .requestNotificationPermission();
                      }
                      await widget.onSave(_draftRule);
                      if (!mounted) return;
                      if (_enabled) {
                        final canExact = await PrayerReminderService.instance
                            .canScheduleExactAlarms();
                        if (!canExact && mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: const Text(
                                  'Izinkan alarm tepat waktu agar pop-up tepat menit saat layar mati.'),
                              action: SnackBarAction(
                                label: 'Izinkan',
                                onPressed: () => PrayerReminderService.instance
                                    .openExactAlarmSettings(),
                              ),
                            ),
                          );
                        }
                      }
                      if (mounted) navigator.pop();
                    },
              child: Text(
                _saving ? 'Menyimpan...' : 'Simpan Timer',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 2. HALAMAN TAMBAH WAKTU SALAT (SALAT MALAM, DHUHA, DLL)
// ============================================================
class AddCustomPrayerPage extends StatefulWidget {
  final ThemeColors tc;
  final DailyPrayerSchedule schedule;
  final DailyPrayerSchedule? tomorrowSchedule;
  final Future<void> Function(PrayerReminderRule created) onCreate;

  const AddCustomPrayerPage({
    super.key,
    required this.tc,
    required this.schedule,
    required this.tomorrowSchedule,
    required this.onCreate,
  });

  @override
  State<AddCustomPrayerPage> createState() => _AddCustomPrayerPageState();
}

class _AddCustomPrayerPageState extends State<AddCustomPrayerPage> {
  late final DateTime _dhuhaSuggested;
  late final DateTime _tahajudSuggested;
  String _presetKey = 'tahajud';
  late final TextEditingController _nameCtrl;
  late final TextEditingController _minCtrl;
  late TimeOfDay _selectedTime;
  int _minutesBefore = 5;
  ReminderAlertMode _alertMode = ReminderAlertMode.notifAndVibrate;
  ReminderSoundType _soundType = ReminderSoundType.defaultNotif;
  String? _customSoundUri;
  String? _customSoundName;
  int _vibrateCount = 3;
  int _vibrateDurationSec = 2;
  bool _saving = false;

  ThemeColors get tc => widget.tc;

  @override
  void initState() {
    super.initState();
    _dhuhaSuggested = PrayerCalculator.suggestedDhuhaTime(widget.schedule);
    _tahajudSuggested = widget.tomorrowSchedule != null
        ? PrayerCalculator.suggestedTahajudTime(
            widget.schedule, widget.tomorrowSchedule!)
        : DateTime(widget.schedule.date.year, widget.schedule.date.month,
            widget.schedule.date.day, 3, 15);
    _nameCtrl = TextEditingController(text: 'Shalat Malam (Tahajud)');
    _minCtrl = TextEditingController(text: '5');
    _selectedTime = TimeOfDay(
      hour: _tahajudSuggested.hour,
      minute: _tahajudSuggested.minute,
    );
  }

  @override
  void dispose() {
    PrayerReminderService.instance.stopSoundPreview();
    _nameCtrl.dispose();
    _minCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Tambah Waktu Salat',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Jenis Salat Sunnah',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: tc.tx2,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Shalat Malam'),
                    selected: _presetKey == 'tahajud',
                    selectedColor: tc.primary.withValues(alpha: 0.16),
                    onSelected: (_) => setState(() {
                      _presetKey = 'tahajud';
                      _nameCtrl.text = 'Shalat Malam (Tahajud)';
                      _selectedTime = TimeOfDay(
                        hour: _tahajudSuggested.hour,
                        minute: _tahajudSuggested.minute,
                      );
                    }),
                  ),
                  ChoiceChip(
                    label: const Text('Shalat Dhuha'),
                    selected: _presetKey == 'dhuha',
                    selectedColor: tc.primary.withValues(alpha: 0.16),
                    onSelected: (_) => setState(() {
                      _presetKey = 'dhuha';
                      _nameCtrl.text = 'Shalat Dhuha';
                      _selectedTime = TimeOfDay(
                        hour: _dhuhaSuggested.hour,
                        minute: _dhuhaSuggested.minute,
                      );
                    }),
                  ),
                  ChoiceChip(
                    label: const Text('Shalat Witir'),
                    selected: _presetKey == 'witir',
                    selectedColor: tc.primary.withValues(alpha: 0.16),
                    onSelected: (_) => setState(() {
                      _presetKey = 'witir';
                      _nameCtrl.text = 'Shalat Witir';
                      _selectedTime = const TimeOfDay(hour: 20, minute: 30);
                    }),
                  ),
                  ChoiceChip(
                    label: const Text('Lainnya'),
                    selected: _presetKey == 'custom',
                    selectedColor: tc.primary.withValues(alpha: 0.16),
                    onSelected: (_) => setState(() {
                      _presetKey = 'custom';
                      _nameCtrl.clear();
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  color: tc.tx1,
                ),
                decoration: InputDecoration(
                  labelText: 'Nama Waktu Salat',
                  hintText: 'Mis. Shalat Dhuha, Rawatib, Hajat',
                  filled: true,
                  fillColor: tc.bg2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _selectedTime,
                  );
                  if (picked != null) setState(() => _selectedTime = picked);
                },
                borderRadius: BorderRadius.circular(14),
                child: _sectionCard(
                  tc: tc,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Jam Salat',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          color: tc.tx1,
                        ),
                      ),
                      Text(
                        '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: tc.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _MinutesBeforeSelector(
                tc: tc,
                minutesBefore: _minutesBefore,
                controller: _minCtrl,
                onChanged: (val) => setState(() => _minutesBefore = val),
              ),
              const SizedBox(height: 14),
              _AlertModeSelector(
                tc: tc,
                selected: _alertMode,
                onChanged: (m) => setState(() => _alertMode = m),
              ),
              if (_alertMode != ReminderAlertMode.notifOnly) ...[
                const SizedBox(height: 14),
                _VibrationSettingsCard(
                  tc: tc,
                  vibrateCount: _vibrateCount,
                  vibrateDurationSec: _vibrateDurationSec,
                  onCountChanged: (c) => setState(() => _vibrateCount = c),
                  onDurationChanged: (d) =>
                      setState(() => _vibrateDurationSec = d),
                ),
              ],
              if (_alertMode != ReminderAlertMode.vibrateOnly) ...[
                const SizedBox(height: 14),
                _SoundSelectorCard(
                  tc: tc,
                  soundType: _soundType,
                  customSoundName: _customSoundName,
                  customSoundUri: _customSoundUri,
                  onSoundChanged: (type, uri, name) => setState(() {
                    _soundType = type;
                    if (uri != null) _customSoundUri = uri;
                    if (name != null) _customSoundName = name;
                  }),
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tc.primaryBg,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _saving
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      setState(() => _saving = true);
                      final label = _nameCtrl.text.trim().isEmpty
                          ? 'Shalat Sunnah'
                          : _nameCtrl.text.trim();
                      await PrayerReminderService.instance
                          .requestNotificationPermission();
                      final created = PrayerReminderRule(
                        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                        label: label,
                        enabled: true,
                        minutesBefore: _minutesBefore,
                        alertMode: _alertMode,
                        soundType: _soundType,
                        customSoundUri: _customSoundUri,
                        customSoundName: _customSoundName,
                        vibrateCount: _vibrateCount,
                        vibrateDurationSec: _vibrateDurationSec,
                        isCustom: true,
                        hour: _selectedTime.hour,
                        minute: _selectedTime.minute,
                        presetKey: _presetKey,
                      );
                      await widget.onCreate(created);
                      if (mounted) navigator.pop();
                    },
              child: Text(
                _saving ? 'Menyimpan...' : 'Simpan & Aktifkan Pengingat',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 3. HALAMAN PENGATURAN JADWAL SALAT (DARI ICON SETTING TOPBAR)
// ============================================================
class PrayerScheduleSettingsPage extends StatefulWidget {
  final ThemeColors tc;
  final PrayerSettings initialSettings;
  final Future<void> Function(PrayerSettings updated) onSave;

  const PrayerScheduleSettingsPage({
    super.key,
    required this.tc,
    required this.initialSettings,
    required this.onSave,
  });

  @override
  State<PrayerScheduleSettingsPage> createState() =>
      _PrayerScheduleSettingsPageState();
}

class _PrayerScheduleSettingsPageState
    extends State<PrayerScheduleSettingsPage> {
  late PrayerSettings _draft;
  bool _saving = false;

  ThemeColors get tc => widget.tc;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialSettings;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Pengaturan Jadwal & Kiblat',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionCard(
                tc: tc,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: tc.primary,
                  title: Text(
                    'Utamakan Data Kemenag RI',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: tc.tx1,
                    ),
                  ),
                  subtitle: Text(
                    'Unduh 1× per bulan untuk cache offline, otomatis fallback ke hitungan lokal bila tidak ada internet.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      color: tc.tx3,
                    ),
                  ),
                  value: _draft.preferKemenagApi,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(preferKemenagApi: v),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Metode Perhitungan Lokal (Fallback)',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: tc.tx2,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<PrayerMethod>(
                initialValue: _draft.method,
                dropdownColor: tc.bg2,
                isExpanded: true,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: tc.tx1,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: tc.bg2,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: tc.bd),
                  ),
                ),
                items: PrayerMethod.values
                    .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(m.label),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _draft = _draft.copyWith(method: v));
                  }
                },
              ),
              const SizedBox(height: 14),
              Text(
                'Mazhab Waktu Ashar',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: tc.tx2,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text("Syafi'i / Jumhur"),
                      selected: _draft.madhab == AsrMadhab.shafi,
                      selectedColor: tc.primary.withValues(alpha: 0.2),
                      onSelected: (_) => setState(
                        () => _draft = _draft.copyWith(madhab: AsrMadhab.shafi),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Hanafi'),
                      selected: _draft.madhab == AsrMadhab.hanafi,
                      selectedColor: tc.primary.withValues(alpha: 0.2),
                      onSelected: (_) => setState(
                        () => _draft = _draft.copyWith(madhab: AsrMadhab.hanafi),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Koreksi Manual Menit',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: tc.tx2,
                ),
              ),
              const SizedBox(height: 6),
              _sectionCard(
                tc: tc,
                child: Column(
                  children: [
                    _offsetRow('Subuh', _draft.subuhOffset, (val) {
                      setState(
                          () => _draft = _draft.copyWith(subuhOffset: val));
                    }),
                    _offsetRow('Dzuhur', _draft.dzuhurOffset, (val) {
                      setState(
                          () => _draft = _draft.copyWith(dzuhurOffset: val));
                    }),
                    _offsetRow('Ashar', _draft.asharOffset, (val) {
                      setState(
                          () => _draft = _draft.copyWith(asharOffset: val));
                    }),
                    _offsetRow('Maghrib', _draft.maghribOffset, (val) {
                      setState(
                          () => _draft = _draft.copyWith(maghribOffset: val));
                    }),
                    _offsetRow('Isya', _draft.isyaOffset, (val) {
                      setState(() => _draft = _draft.copyWith(isyaOffset: val));
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tc.primaryBg,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _saving
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      setState(() => _saving = true);
                      await widget.onSave(_draft);
                      if (mounted) navigator.pop();
                    },
              child: Text(
                _saving ? 'Menyimpan...' : 'Simpan Pengaturan',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _offsetRow(String label, int val, void Function(int) onChange) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: tc.tx1,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.remove_circle_outline, size: 20, color: tc.tx2),
            onPressed: val > -15 ? () => onChange(val - 1) : null,
          ),
          SizedBox(
            width: 48,
            child: Text(
              '${val >= 0 ? '+' : ''}$val m',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: val == 0 ? tc.tx3 : tc.primary,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.add_circle_outline, size: 20, color: tc.primary),
            onPressed: val < 15 ? () => onChange(val + 1) : null,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 4. HALAMAN INFO TRUE NORTH & KALIBRASI
// ============================================================
class TrueNorthInfoPage extends StatelessWidget {
  final ThemeColors tc;
  final double qiblaBearing;
  final double distanceKm;
  final double declination;
  final UserLocation location;

  const TrueNorthInfoPage({
    super.key,
    required this.tc,
    required this.qiblaBearing,
    required this.distanceKm,
    required this.declination,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Tentang True North & Kalibrasi',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoCard(
                'True North vs Magnetic North',
                'Arah Kiblat (${qiblaBearing.toStringAsFixed(1)}°) dihitung terhadap True North (kutub utara geografis). Sensor kompas HP membaca kutub magnet bumi; selisihnya (deklinasi magnetik di lokasi ini: ${declination >= 0 ? '+' : ''}${declination.toStringAsFixed(1)}°) telah dikoreksi otomatis.',
              ),
              const SizedBox(height: 12),
              _infoCard(
                'Cara Kalibrasi Sensor',
                'Jauhkan HP dari benda logam/magnet (casing magnetik, meja besi). Pegang HP mendatar lalu gerakkan membentuk pola angka 8 beberapa kali sampai indikator sensor kembali stabil.',
              ),
              const SizedBox(height: 12),
              _infoCard(
                'Koordinat Lokasi & Ka\'bah',
                'Lokasi Anda: ${location.lat.toStringAsFixed(4)}, ${location.lng.toStringAsFixed(4)} (${distanceKm.round()} km dari Ka\'bah).',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard(String title, String body) {
    return _sectionCard(
      tc: tc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: tc.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              height: 1.55,
              color: tc.tx2,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 5. HALAMAN PILIH LOKASI / KOTA KEMENAG / INPUT KOORDINAT MANUAL
// ============================================================
class LocationPickerPage extends StatefulWidget {
  final ThemeColors tc;
  final UserLocation currentLocation;
  final Future<void> Function() onSelectGps;
  final Future<void> Function(KemenagCity city) onSelectCity;
  final Future<void> Function(double lat, double lng, String label)
      onManualCoords;

  const LocationPickerPage({
    super.key,
    required this.tc,
    required this.currentLocation,
    required this.onSelectGps,
    required this.onSelectCity,
    required this.onManualCoords,
  });

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _latCtrl = TextEditingController();
  final TextEditingController _lngCtrl = TextEditingController();
  final TextEditingController _labelCtrl = TextEditingController();

  List<KemenagCity> _cities = [];
  List<KemenagCity> _filtered = [];
  bool _loading = true;
  bool _showManualCoords = false;

  ThemeColors get tc => widget.tc;

  @override
  void initState() {
    super.initState();
    _latCtrl.text = widget.currentLocation.lat.toStringAsFixed(4);
    _lngCtrl.text = widget.currentLocation.lng.toStringAsFixed(4);
    _loadCities();
    _searchCtrl.addListener(_filter);
  }

  Future<void> _loadCities() async {
    final list = await KemenagPrayerService.instance.getCities();
    if (!mounted) return;
    setState(() {
      _cities = list;
      _filtered = list;
      _loading = false;
    });
  }

  void _filter() {
    final q = _searchCtrl.text.trim().toUpperCase();
    setState(() {
      _filtered = q.isEmpty
          ? _cities
          : _cities.where((c) => c.name.toUpperCase().contains(q)).toList();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Pilih Lokasi / Kota',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () =>
                setState(() => _showManualCoords = !_showManualCoords),
            icon: Icon(
              _showManualCoords
                  ? Icons.list_alt_rounded
                  : Icons.edit_location_alt_outlined,
              size: 16,
              color: Colors.white,
            ),
            label: Text(
              _showManualCoords ? 'Daftar Kota' : 'Koordinat',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tc.primary,
                    side: BorderSide(color: tc.primary.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  onPressed: () async {
                    Navigator.pop(context);
                    await widget.onSelectGps();
                  },
                  icon: const Icon(Icons.my_location_rounded, size: 17),
                  label: const Text(
                    'Deteksi Otomatis via GPS',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (_showManualCoords)
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        TextField(
                          controller: _labelCtrl,
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              color: tc.tx1),
                          decoration: InputDecoration(
                            labelText: 'Nama Lokasi (opsional)',
                            filled: true,
                            fillColor: tc.bg2,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _latCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        signed: true, decimal: true),
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    color: tc.tx1),
                                decoration: InputDecoration(
                                  labelText: 'Latitude',
                                  filled: true,
                                  fillColor: tc.bg2,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _lngCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        signed: true, decimal: true),
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    color: tc.tx1),
                                decoration: InputDecoration(
                                  labelText: 'Longitude',
                                  filled: true,
                                  fillColor: tc.bg2,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tc.primaryBg,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final lat = double.tryParse(_latCtrl.text.trim());
                              final lng = double.tryParse(_lngCtrl.text.trim());
                              if (lat != null &&
                                  lng != null &&
                                  lat >= -90 &&
                                  lat <= 90 &&
                                  lng >= -180 &&
                                  lng <= 180) {
                                Navigator.pop(context);
                                await widget.onManualCoords(
                                    lat, lng, _labelCtrl.text.trim());
                              }
                            },
                            child: const Text('Gunakan Koordinat Ini'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                TextField(
                  controller: _searchCtrl,
                  style: TextStyle(
                      fontFamily: 'Poppins', fontSize: 13, color: tc.tx1),
                  decoration: InputDecoration(
                    hintText: 'Cari kota/kabupaten (mis. Bogor, Bandung)',
                    hintStyle: TextStyle(fontSize: 12.5, color: tc.tx3),
                    prefixIcon: Icon(Icons.search, size: 18, color: tc.tx3),
                    filled: true,
                    fillColor: tc.bg2,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: tc.bd),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: tc.bd),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _loading
                      ? Center(
                          child: CircularProgressIndicator(color: tc.primary))
                      : ListView.builder(
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) {
                            final city = _filtered[i];
                            final active =
                                widget.currentLocation.kemenagCityId == city.id;
                            return ListTile(
                              dense: true,
                              title: Text(
                                city.name,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: active
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                  color: active ? tc.primary : tc.tx1,
                                ),
                              ),
                              trailing: active
                                  ? Icon(Icons.check_circle_rounded,
                                      color: tc.primary, size: 18)
                                  : null,
                              onTap: () async {
                                Navigator.pop(context);
                                await widget.onSelectCity(city);
                              },
                            );
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SHARED SUB-WIDGETS UNTUK PENGATURAN TIMER, GETAR, & SOUND
// ============================================================
Widget _sectionCard({required ThemeColors tc, required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: tc.bg2,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: tc.bd),
    ),
    child: child,
  );
}

class _MinutesBeforeSelector extends StatelessWidget {
  final ThemeColors tc;
  final int minutesBefore;
  final TextEditingController controller;
  final void Function(int value) onChanged;

  const _MinutesBeforeSelector({
    required this.tc,
    required this.minutesBefore,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _sectionCard(
      tc: tc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Waktu Pengingat Sebelum Salat',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: tc.tx1,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [0, 5, 10, 15, 30].map((m) {
              final selected = minutesBefore == m;
              return ChoiceChip(
                label: Text(m == 0 ? 'Tepat' : '$m menit'),
                selected: selected,
                selectedColor: tc.primary.withValues(alpha: 0.16),
                onSelected: (_) {
                  controller.text = '$m';
                  onChanged(m);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Custom menit:',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: tc.tx2,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.remove_circle_outline,
                    size: 20, color: tc.tx2),
                onPressed: minutesBefore > 0
                    ? () {
                        final next = minutesBefore - 1;
                        controller.text = '$next';
                        onChanged(next);
                      }
                    : null,
              ),
              SizedBox(
                width: 68,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: tc.tx1,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    suffixText: 'm',
                    filled: true,
                    fillColor: tc.bg1,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: tc.bd),
                    ),
                  ),
                  onChanged: (v) {
                    final parsed = int.tryParse(v.trim());
                    if (parsed != null && parsed >= 0 && parsed <= 180) {
                      onChanged(parsed);
                    }
                  },
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle_outline,
                    size: 20, color: tc.primary),
                onPressed: minutesBefore < 180
                    ? () {
                        final next = minutesBefore + 1;
                        controller.text = '$next';
                        onChanged(next);
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlertModeSelector extends StatelessWidget {
  final ThemeColors tc;
  final ReminderAlertMode selected;
  final void Function(ReminderAlertMode mode) onChanged;

  const _AlertModeSelector({
    required this.tc,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _sectionCard(
      tc: tc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jenis Pengingat',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: tc.tx1,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ReminderAlertMode.values.map((mode) {
              return ChoiceChip(
                label: Text(mode.label),
                selected: selected == mode,
                selectedColor: tc.primary.withValues(alpha: 0.16),
                onSelected: (_) => onChanged(mode),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _VibrationSettingsCard extends StatelessWidget {
  final ThemeColors tc;
  final int vibrateCount;
  final int vibrateDurationSec;
  final void Function(int count) onCountChanged;
  final void Function(int sec) onDurationChanged;

  const _VibrationSettingsCard({
    required this.tc,
    required this.vibrateCount,
    required this.vibrateDurationSec,
    required this.onCountChanged,
    required this.onDurationChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _sectionCard(
      tc: tc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengaturan Getar HP (Bisa >1× agar Berbeda)',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: tc.tx1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Jumlah getaran: $vibrateCount×',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              color: tc.tx2,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [1, 2, 3, 5].map((c) {
              return ChoiceChip(
                label: Text('${c}x'),
                selected: vibrateCount == c,
                selectedColor: tc.primary.withValues(alpha: 0.16),
                onSelected: (_) => onCountChanged(c),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Durasi total getar',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: tc.tx2,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.remove_circle_outline,
                    size: 20, color: tc.tx2),
                onPressed: vibrateDurationSec > 1
                    ? () => onDurationChanged(vibrateDurationSec - 1)
                    : null,
              ),
              Text(
                '$vibrateDurationSec detik',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: tc.primary,
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle_outline,
                    size: 20, color: tc.primary),
                onPressed: vibrateDurationSec < 10
                    ? () => onDurationChanged(vibrateDurationSec + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SoundSelectorCard extends StatefulWidget {
  final ThemeColors tc;
  final ReminderSoundType soundType;
  final String? customSoundName;
  final String? customSoundUri;
  final void Function(ReminderSoundType type, String? uri, String? name)
      onSoundChanged;

  const _SoundSelectorCard({
    required this.tc,
    required this.soundType,
    required this.customSoundName,
    required this.customSoundUri,
    required this.onSoundChanged,
  });

  @override
  State<_SoundSelectorCard> createState() => _SoundSelectorCardState();
}

class _SoundSelectorCardState extends State<_SoundSelectorCard> {
  bool _previewing = false;

  @override
  Widget build(BuildContext context) {
    final tc = widget.tc;
    return _sectionCard(
      tc: tc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pilihan Suara / Sound',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: tc.tx1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () async {
                  if (_previewing) {
                    await PrayerReminderService.instance.stopSoundPreview();
                    if (mounted) setState(() => _previewing = false);
                  } else {
                    if (mounted) setState(() => _previewing = true);
                    await PrayerReminderService.instance.previewSound(
                      soundType: widget.soundType,
                      customSoundUri: widget.customSoundUri,
                    );
                  }
                },
                icon: Icon(
                  _previewing
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_outlined,
                  size: 16,
                  color: tc.primary,
                ),
                label: Text(
                  _previewing ? 'Hentikan' : 'Putar',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    color: tc.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ReminderSoundType.values.map((t) {
              return ChoiceChip(
                label: Text(t.label),
                selected: widget.soundType == t,
                selectedColor: tc.primary.withValues(alpha: 0.16),
                onSelected: (_) {
                  widget.onSoundChanged(t, null, null);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await PrayerReminderService.instance
                        .pickCustomAudioFile();
                    if (picked != null) {
                      widget.onSoundChanged(
                        ReminderSoundType.customFile,
                        picked.uri,
                        picked.name,
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tc.primary,
                    side: BorderSide(color: tc.primary.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.audio_file_outlined, size: 16),
                  label: const Text(
                    'File Audio HP',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await PrayerReminderService.instance
                        .pickSystemRingtone();
                    if (picked != null) {
                      widget.onSoundChanged(
                        ReminderSoundType.customFile,
                        picked.uri,
                        picked.name,
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tc.primary,
                    side: BorderSide(color: tc.primary.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.music_note_outlined, size: 16),
                  label: const Text(
                    'Nada Sistem HP',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          if (widget.soundType == ReminderSoundType.customFile) ...[
            const SizedBox(height: 8),
            Text(
              widget.customSoundName != null &&
                      widget.customSoundName!.isNotEmpty
                  ? 'Sound terpilih: ${widget.customSoundName}'
                  : 'Belum ada file audio dipilih (akan memakai nada notifikasi standar).',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11.5,
                color: widget.customSoundName != null ? tc.primary : tc.tx3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 5. HALAMAN JADWAL IMSAKIYAH RAMADHAN & BULANAN (KEMENAG RI)
// ============================================================
class ImsakiyahSchedulePage extends StatefulWidget {
  final ThemeColors tc;
  final UserLocation location;
  final PrayerSettings settings;
  final PrayerReminderRule imsakRule;
  final PrayerReminderRule maghribRule;
  final Future<void> Function(PrayerReminderRule rule, DateTime time)
      onConfigureRule;

  const ImsakiyahSchedulePage({
    super.key,
    required this.tc,
    required this.location,
    required this.settings,
    required this.imsakRule,
    required this.maghribRule,
    required this.onConfigureRule,
  });

  @override
  State<ImsakiyahSchedulePage> createState() => _ImsakiyahSchedulePageState();
}

class _ImsakiyahSchedulePageState extends State<ImsakiyahSchedulePage> {
  bool _ramadhanMode = true;
  late int _hijriYear;
  late DateTime _gregorianMonth;
  bool _loading = true;
  List<RamadhanImsakiyahDay> _ramadhanDays = [];
  List<DailyPrayerSchedule> _monthlyDays = [];

  ThemeColors get tc => widget.tc;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _hijriYear = HijriConverter.targetRamadhanHijriYear(now);
    _gregorianMonth = DateTime(now.year, now.month, 1);
    _loadData();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    if (mounted) setState(() => _loading = true);
    if (_ramadhanMode) {
      final list = await KemenagPrayerService.instance.getRamadhanImsakiyah(
        location: widget.location,
        settings: widget.settings,
        hijriYear: _hijriYear,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _ramadhanDays = list;
        _loading = false;
      });
    } else {
      final list = await KemenagPrayerService.instance.getMonthlySchedules(
        location: widget.location,
        year: _gregorianMonth.year,
        month: _gregorianMonth.month,
        settings: widget.settings,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _monthlyDays = list;
        _loading = false;
      });
    }
  }

  String _hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _shortDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  String _monthTitle(DateTime d) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final bool hasKemenag = _ramadhanMode
        ? (_ramadhanDays.isNotEmpty && _ramadhanDays.first.schedule.isFromKemenagApi)
        : (_monthlyDays.isNotEmpty && _monthlyDays.first.isFromKemenagApi);

    return Scaffold(
      backgroundColor: tc.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.g,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jadwal Imsakiyah & Puasa',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              widget.location.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Perbarui Data',
            onPressed: () => _loadData(forceRefresh: true),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Switch Mode: Ramadhan vs Bulanan
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              color: tc.bg2,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _modeTab(
                          label: 'Imsakiyah Ramadhan',
                          active: _ramadhanMode,
                          onTap: () {
                            if (!_ramadhanMode) {
                              setState(() => _ramadhanMode = true);
                              _loadData();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _modeTab(
                          label: 'Jadwal Bulanan',
                          active: !_ramadhanMode,
                          onTap: () {
                            if (_ramadhanMode) {
                              setState(() => _ramadhanMode = false);
                              _loadData();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.chevron_left_rounded, color: tc.tx1),
                        onPressed: () {
                          setState(() {
                            if (_ramadhanMode) {
                              _hijriYear--;
                            } else {
                              _gregorianMonth = DateTime(
                                _gregorianMonth.year,
                                _gregorianMonth.month - 1,
                                1,
                              );
                            }
                          });
                          _loadData();
                        },
                      ),
                      Column(
                        children: [
                          Text(
                            _ramadhanMode
                                ? 'Ramadhan $_hijriYear H'
                                : _monthTitle(_gregorianMonth),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: tc.primary,
                            ),
                          ),
                          if (_ramadhanMode && _ramadhanDays.isNotEmpty)
                            Text(
                              '${_shortDate(_ramadhanDays.first.schedule.date)} – ${_shortDate(_ramadhanDays.last.schedule.date)} ${_ramadhanDays.last.schedule.date.year}',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: tc.tx3,
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.chevron_right_rounded, color: tc.tx1),
                        onPressed: () {
                          setState(() {
                            if (_ramadhanMode) {
                              _hijriYear++;
                            } else {
                              _gregorianMonth = DateTime(
                                _gregorianMonth.year,
                                _gregorianMonth.month + 1,
                                1,
                              );
                            }
                          });
                          _loadData();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Quick alarm buttons for Sahur (Imsak) & Buka Puasa (Maghrib)
                  Row(
                    children: [
                      Expanded(
                        child: _quickAlarmButton(
                          label: 'Alarm Imsak',
                          rule: widget.imsakRule,
                          onTap: () async {
                            final t = (_ramadhanDays.isNotEmpty
                                    ? _ramadhanDays.first.schedule
                                    : _monthlyDays.isNotEmpty
                                        ? _monthlyDays.first
                                        : null)
                                ?.effectiveImsak;
                            if (t != null) {
                              await widget.onConfigureRule(widget.imsakRule, t);
                              if (mounted) setState(() {});
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickAlarmButton(
                          label: 'Alarm Buka',
                          rule: widget.maghribRule,
                          onTap: () async {
                            final t = (_ramadhanDays.isNotEmpty
                                    ? _ramadhanDays.first.schedule
                                    : _monthlyDays.isNotEmpty
                                        ? _monthlyDays.first
                                        : null)
                                ?.maghrib;
                            if (t != null) {
                              await widget.onConfigureRule(widget.maghribRule, t);
                              if (mounted) setState(() {});
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Table Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.g,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: _ramadhanMode ? 68 : 58,
                    child: Text(
                      _ramadhanMode ? 'Ramadhan' : 'Tgl',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  _headerCell('Imsak', highlight: true),
                  _headerCell('Subuh'),
                  _headerCell('Dzuhur'),
                  _headerCell('Ashar'),
                  _headerCell('Maghrib', highlight: true),
                  _headerCell('Isya'),
                ],
              ),
            ),
            // Table Body
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: tc.primary))
                  : ListView.builder(
                      itemCount: _ramadhanMode
                          ? _ramadhanDays.length
                          : _monthlyDays.length,
                      itemBuilder: (_, idx) {
                        final sched = _ramadhanMode
                            ? _ramadhanDays[idx].schedule
                            : _monthlyDays[idx];
                        final isToday = _isToday(sched.date);
                        final rowBg = isToday
                            ? tc.primary.withValues(alpha: tc.isDark ? 0.22 : 0.12)
                            : (idx.isEven
                                ? tc.bg1
                                : tc.bg2.withValues(alpha: 0.55));
                        final leftLabel = _ramadhanMode
                            ? '${_ramadhanDays[idx].ramadhanDay} · ${_shortDate(sched.date)}'
                            : _shortDate(sched.date);

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: rowBg,
                            border: Border(
                              bottom: BorderSide(color: tc.bd, width: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: _ramadhanMode ? 68 : 58,
                                child: Text(
                                  leftLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    fontWeight: isToday
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isToday ? tc.primary : tc.tx1,
                                  ),
                                ),
                              ),
                              _timeCell(_hm(sched.effectiveImsak),
                                  accent: true, bold: isToday),
                              _timeCell(_hm(sched.subuh), bold: isToday),
                              _timeCell(_hm(sched.dzuhur), bold: isToday),
                              _timeCell(_hm(sched.ashar), bold: isToday),
                              _timeCell(_hm(sched.maghrib),
                                  accent: true, bold: isToday),
                              _timeCell(_hm(sched.isya), bold: isToday),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: tc.bg2,
                border: Border(top: BorderSide(color: tc.bd, width: 0.6)),
              ),
              child: Text(
                hasKemenag
                    ? 'Sumber: Bimas Islam Kemenag RI (tersimpan offline). Awal Ramadhan mengikuti ketetapan resmi Sidang Isbat Kemenag.'
                    : 'Sumber: Perhitungan astronomi lokal (offline). Awal Ramadhan perkiraan hisab.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10.5,
                  color: tc.tx3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? tc.primaryBg : tc.bg1,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? tc.primary : tc.bd,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: active ? Colors.white : tc.tx2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickAlarmButton({
    required String label,
    required PrayerReminderRule rule,
    required VoidCallback onTap,
  }) {
    final active = rule.enabled;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? tc.primary.withValues(alpha: 0.14) : tc.bg1,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? tc.primary : tc.bd,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              active ? Icons.alarm_on_rounded : Icons.alarm_add_outlined,
              size: 14,
              color: active ? tc.primary : tc.tx3,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                active
                    ? '$label (${rule.minutesBefore == 0 ? "Tepat" : "-${rule.minutesBefore}m"})'
                    : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? tc.primary : tc.tx3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerCell(String text, {bool highlight = false}) {
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
          color: highlight ? const Color(0xFFA8F0CE) : Colors.white,
        ),
      ),
    );
  }

  Widget _timeCell(String text, {bool accent = false, bool bold = false}) {
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10.5,
          fontWeight: (accent || bold) ? FontWeight.w600 : FontWeight.w400,
          color: accent ? tc.primary : tc.tx1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
