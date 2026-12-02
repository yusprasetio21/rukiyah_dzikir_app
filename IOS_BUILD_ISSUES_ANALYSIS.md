# Analisis Masalah Build iOS: Icon Tidak Tampil & Force Close di iPhone 7

**Project:** Rukiyah Dzikir  
**Tanggal Analisis:** 29 November 2026  
**Flutter Version:** 3.38.5 (Channel stable)  
**iOS Deployment Target:** 13.0  

---

## 📋 Ringkasan Masalah

| Masalah | Status | Prioritas |
|---------|--------|-----------|
| **App Icon tidak tampil (muncul icon Flutter default)** | ✅ Teridentifikasi | Tinggi |
| **Force Close / Crash di iPhone 7** | ✅ Teridentifikasi | Tinggi |

---

## 🔍 Analisis Masalah #1: App Icon Tidak Tampil

### Gejala
- Build iOS berhasil tapi icon yang muncul adalah icon Flutter default (biru dengan logo Flutter)
- Custom icon dari `assets/icon/icon.png` tidak diterapkan

### Penyebab Utama

#### 1. **`flutter_launcher_icons` Belum Dijalankan dengan Benar**
Meskipun sudah dikonfigurasi di `pubspec.yaml`:
```yaml
flutter_launcher_icons:
  android: false
  ios: true
  image_path: "assets/icon/icon.png"
  remove_alpha_ios: true
```

**File icon sudah di-generate** di `ios/Runner/Assets.xcassets/AppIcon.appiconset/` (terlihat dari timestamp hari ini 01:24), tapi **Info.plist tidak memiliki key `CFBundleIconName`**.

#### 2. **Missing `CFBundleIconName` di Info.plist**
File `ios/Runner/Info.plist` saat ini **tidak mendefinisikan** `CFBundleIconName`. iOS butuh key ini untuk mengetahui nama asset catalog yang dipakai.

```xml
<!-- HARUS DITAMBAHKAN ke Info.plist -->
<key>CFBundleIconName</key>
<string>AppIcon</string>
```

#### 3. **`remove_alpha_ios: true` Bisa Bermasalah**
Jika source icon (`assets/icon/icon.png`) memiliki **transparensi/alpha channel**, setting ini akan menghapus alpha channel. iOS **memerlukan icon tanpa transparansi** (opaque). Jika source icon sudah opaque, setting ini aman. Tapi jika tidak, bisa menyebabkan icon tidak valid.

### Verifikasi Status Icon
```bash
# File icon source
assets/icon/icon.png → 153 KB (sudah ada)

# Generated icons di iOS (29 Nov 2026 01:24)
ios/Runner/Assets.xcassets/AppIcon.appiconset/
├── Contents.json          # Konfigurasi 26 ukuran icon ✅
├── Icon-App-1024x1024@1x.png  # 511 KB (App Store)
├── Icon-App-60x60@2x.png      # 20 KB (iPhone @2x)
├── Icon-App-60x60@3x.png      # 39 KB (iPhone @3x)
└── ... 23 file lainnya ✅
```

### Solusi Masalah Icon

#### **Langkah 1: Tambahkan CFBundleIconName ke Info.plist**
```xml
<!-- ios/Runner/Info.plist - tambahkan sebelum </dict> -->
<key>CFBundleIconName</key>
<string>AppIcon</string>
```

#### **Langkah 2: Jalankan Ulang flutter_launcher_icons**
```bash
flutter pub get
flutter pub run flutter_launcher_icons:main
```

#### **Langkah 3: Clean Build & Rebuild**
```bash
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter build ios --release
```

#### **Langkah 4: Verifikasi di Xcode**
1. Buka `ios/Runner.xcworkspace` di Xcode
2. Pilih **Runner** target → **General** tab
3. Pastikan **App Icons Source** = `AppIcon` (dari Assets.xcassets)
4. Pastikan **Deployment Target** = 13.0 atau lebih tinggi

---

## 🔍 Analisis Masalah #2: Force Close di iPhone 7

### Spesifikasi iPhone 7
| Spec | Nilai |
|------|-------|
| **Chip** | A10 Fusion (64-bit, ARM64) |
| **RAM** | **2 GB** ← **KRITIS** |
| **iOS Max** | 15.8.3 |
| **Arsitektur** | arm64 (tidak support armv7/32-bit) |
| **Magnetometer** | Ada (untuk kompas) |
| **GPS** | Ada |

### Penyebab Potensial Crash

#### 1. **Memory Pressure (Paling Mungkin) 🔴**
App melakukan **operasi berat di startup** (di `main.dart` → `HomeScreen.initState()`):

```dart
// main.dart - dijalankan SEBELUM runApp()
await Future.wait([
  if (AppConfig.enableAds) MobileAds.instance.initialize(),
  prefs.init(),
]);

// HomeScreen.initState() → postFrameCallback
_initCacheAndPreload();  // ← BERAT!
_syncPrayerAlarmsOnLaunch();
```

**QuranCacheService.initCache()** melakukan:
- Load **SEMUA cache existing ke memory** (`_loadExistingCache()`)
- Load **quran_all.json** (1.8 MB) ke memory
- **Background download** terjemahan & tajweed untuk **114 surah** (mulai 5 detik setelah launch)

```dart
// quran_cache_service.dart - startBackgroundDownload()
Future.delayed(const Duration(seconds: 5), () async {
  for (int s = 1; s <= 114; s++) {
    await fetchSurahTranslations(s, lang);  // Network call per surah!
    await TajweedFetcher.instance.ensureSurah(s);  // Network call per surah!
    await Future.delayed(const Duration(milliseconds: 150));
  }
});
```

**Di iPhone 7 (2 GB RAM):**
- iOS system: ~1 GB
- Flutter engine: ~100-200 MB
- App memory: bisa melebihi 200-300 MB saat background download
- **Total bisa mendekati/melampaui 2 GB → OOM Kill (Force Close)**

#### 2. **Compass/Magnetometer Issues di iPhone 7 🟡**
`flutter_compass` di iOS bisa bermasalah di iPhone 7:
- iPhone 7 magnetometer sensitif terhadap interferensi
- Kalibrasi kompas sering diminta
- `CompassService` tidak handle error dengan baik (empty `onError: (_) {}`)

```dart
// compass_service.dart
_sub = events.listen(
  (event) { ... },
  onError: (_) {},  // Error di-swallow, tapi stream mungkin broken
);
```

#### 3. **Geolocator Permission/Location Service 🟡**
`LocationService.detectCurrentLocation()` menggunakan `Geolocator` dengan timeout 10 detik. Di iPhone 7 lama, GPS lock bisa lambat.

#### 4. **Network Calls di Startup 🟡**
- `_checkOnline()` → lookup DNS `api.alquran.cloud` (5 detik timeout)
- Background download 114 surah × 2 (terjemahan + tajweed) = 228 network requests

#### 5. **SharedPreferences Migration 🟢**
`PreferencesService._migrateLegacyLastReadIfNeeded()` parsing string kompleks di startup. Biasanya cepat tapi bisa lambat jika data besar.

---

## 🛠️ Solusi untuk Force Close di iPhone 7

### **PRIORITAS 1: Optimasi Memory Startup (Critical)**

#### **A. Defer Heavy Operations**
```dart
// main.dart - JANGAN jalankan heavy ops di sini
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Hanya init yang RINGAN & WAJIB
  await SystemChrome.setPreferredOrientations([...]);
  
  final prefs = PreferencesService.instance;
  await prefs.init();  // Ringan
  
  // JANGAN init cache di sini!
  // QuranCacheService.instance.initCache();  ← PINDAHKAN
  
  runApp(RuqyahApp(savedTheme: prefs.theme));
}
```

#### **B. Lazy Initialize Cache di Background**
```dart
// HomeScreen - gunakan Future.microtask atau Timer
@override
void initState() {
  super.initState();
  // ...
  
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Gunakan microtask agar tidak block frame pertama
    Future.microtask(() => _initCacheAndPreload());
    Future.microtask(() => _syncPrayerAlarmsOnLaunch());
  });
}
```

#### **C. Batasi Background Download di Low-Memory Device**
```dart
// quran_cache_service.dart - tambah check memory/device
Future<void> startBackgroundDownload() async {
  // Skip di device dengan RAM rendah (iPhone 7, 8, SE 1st gen)
  if (_isLowMemoryDevice()) {
    print('⚠️ Skip background download on low-memory device');
    return;
  }
  // ... existing code
}

bool _isLowMemoryDevice() {
  // Heuristik: iPhone 7 = 2GB, iPhone 8 = 2GB, SE1 = 2GB
  // Bisa pakai device_info_plus untuk detect model
  return false; // Implement proper detection
}
```

#### **D. Chunked Loading untuk quran_all.json**
```dart
// Jangan load seluruh 1.8 MB ke memory sekaligus
// Load on-demand per surah/ayah
Future<void> loadQuranAll() async {
  // Hanya load index/metadata, bukan full text
  // Atau gunakan mmap / memory-mapped file
}
```

### **PRIORITAS 2: Error Handling & Crash Prevention**

#### **A. Wrap Critical Sections dengan try-catch**
```dart
// main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await SystemChrome.setPreferredOrientations([...]);
    await PreferencesService.instance.init();
  } catch (e, stack) {
    print('⚠️ Startup error (non-fatal): $e');
    // Log ke crash reporting (Sentry, Firebase Crashlytics, dll)
  }
  
  runApp(RuqyahApp(...));
}
```

#### **B. Compass Service - Better Error Handling**
```dart
// compass_service.dart
_sub = events.listen(
  (event) { ... },
  onError: (error) {
    print('⚠️ Compass error: $error');
    // Jangan biarkan stream broken
    // Emit error reading atau stop gracefully
    if (!_controller.isClosed) {
      _controller.addError(error);
    }
  },
);
```

#### **C. Network Timeout & Retry**
```dart
// quran_cache_service.dart - tambah timeout & retry
final resp = await http.get(url).timeout(
  const Duration(seconds: 15),  // Tingkatkan dari 10/25 detik
  onTimeout: () {
    throw TimeoutException('Request timeout');
  },
);
```

### **PRIORITAS 3: Testing & Debugging di iPhone 7**

#### **A. Tambahkan Crash Reporting**
```yaml
# pubspec.yaml - tambah ke dependencies
dependencies:
  firebase_crashlytics: ^4.0.0
  # atau
  sentry_flutter: ^8.0.0
```

#### **B. Debug Memory Usage**
```dart
// Tambah di main.dart untuk monitoring
if (kDebugMode) {
  Timer.periodic(const Duration(seconds: 10), (_) {
    final info = ProcessInfo.currentRss;
    print('📊 Memory: ${info / 1024 / 1024} MB');
  });
}
```

#### **C. Test di Simulator dengan Memory Limit**
```bash
# Di Xcode: Product → Scheme → Edit Scheme → Run → Diagnostics
# Enable: "Memory Sanitizer" atau set "Memory Limit" untuk simulate low memory
```

---

## 📋 Checklist Perbaikan

### Icon Issues ✅
- [ ] Tambah `CFBundleIconName` ke `ios/Runner/Info.plist`
- [ ] Jalankan `flutter pub run flutter_launcher_icons:main`
- [ ] `flutter clean && flutter pub get`
- [ ] `cd ios && pod install && cd ..`
- [ ] Build & test di device/simulator

### Force Close Issues 🔴
- [ ] **Pindahkan `QuranCacheService.initCache()` dari `main.dart` ke lazy init**
- [ ] **Batasi/skip background download di device 2GB RAM**
- [ ] **Tambah error handling di CompassService**
- [ ] **Tambah crash reporting (Firebase Crashlytics / Sentry)**
- [ ] **Test di iPhone 7 fisik atau simulator dengan memory pressure**

### Optimasi Tambahan 🟡
- [ ] Gunakan `device_info_plus` untuk detect low-memory device
- [ ] Implement on-demand loading untuk Quran data (jangan load all)
- [ ] Cache tajweed/terjemahan ke disk, bukan memory
- [ ] Gunakan `isolate` untuk parsing JSON berat

---

## 🎯 Estimasi Effort

| Task | Effort | Impact |
|------|--------|--------|
| Fix Info.plist + regenerate icons | 15 menit | **Tinggi** (Icon muncul) |
| Defer cache init ke lazy load | 30 menit | **Sangat Tinggi** (Fix crash utama) |
| Skip background download di low-RAM | 30 menit | **Tinggi** |
| Tambah crash reporting | 1 jam | **Sedang** (Debugging future crashes) |
| Optimasi memory Quran cache | 2-4 jam | **Tinggi** (Long term) |

---

## 📱 Testing Checklist untuk iPhone 7

1. **Cold Start** - Buka app dari terminated state
2. **Warm Start** - Buka app dari background
3. **Memory Pressure** - Buka app → tekan Home → buka app lain berat (kamera, games) → kembali ke app
4. **Compass** - Buka halaman Kibla, cek apakah kompas bergerak smooth
5. **GPS** - Coba detect lokasi otomatis
6. **Offline Mode** - Matikan internet, cek apakah cache ayat jalan
7. **Background** - Biarkan app di background 10+ menit, lalu buka lagi

---

## 🔗 File Terkait untuk Diperbaiki

| File | Perubahan |
|------|-----------|
| `ios/Runner/Info.plist` | Tambah `CFBundleIconName` |
| `pubspec.yaml` | Verifikasi `flutter_launcher_icons` config |
| `lib/main.dart` | Hapus `QuranCacheService.initCache()` dari startup |
| `lib/screens/home_screen.dart` | Lazy init cache dengan `Future.microtask` |
| `lib/services/quran_cache_service.dart` | Skip background download di low-RAM, chunked loading |
| `lib/features/qibla/compass_service.dart` | Better error handling |
| `lib/services/preferences_service.dart` | Optimasi migration (optional) |

---

## 💡 Catatan Penting

> **Development di Windows → Build iOS butuh macOS**
> Karena Anda develop di Windows, build/test iOS **harus dilakukan di macOS** (Xcode, Simulator, atau device fisik). Gunakan:
> - **Mac fisik** (paling reliable)
> - **Mac Virtual Machine** (UTM, VMware - butuh Apple Silicon)
> - **Cloud Mac** (MacStadium, GitHub Actions macOS runner, Codemagic)
> 
> File `codemagic.yaml` sudah ada → bisa setup CI/CD di Codemagic untuk build & test otomatis di macOS cloud.

---

**Dibuat oleh:** AI Assistant  
**Untuk:** Project Rukiyah Dzikir  
**Status:** Siap implementasi perbaikan