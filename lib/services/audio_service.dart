import 'dart:io';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class AudioService {
  AudioService._();
  static final instance = AudioService._();

  final _player = AudioPlayer();

  // ── State ──────────────────────────────────────────────────────────────────
  int currentTrackIndex = 0;
  int currentQueueIndex = 0;
  bool get isPlaying => _player.playing;
  Duration get position => _player.position;
  Duration get duration => _player.duration ?? Duration.zero;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get playingStream => _player.playingStream;

  String _reciterId = 'ar.alafasy';
  String get reciterId => _reciterId;
  void setReciter(String id) {
    _reciterId = id;
    stop();
  }

  bool _isLoopMode = false;
  bool get isLoopMode => _isLoopMode;
  void setLoopMode(bool enabled) {
    _isLoopMode = enabled;
    _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);
  }

  // ── URL helpers ────────────────────────────────────────────────────────────

  String _cdnUrl(int surah, int ayah, String reciter) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return 'https://cdn.islamic.network/quran/audio/128/$reciter/$s$a.mp3';
  }

  String _altUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/Alafasy_128kbps/$s$a.mp3';
  }

  // ── Ta'awwudz asset helper ─────────────────────────────────────────────────
  /// Copies the bundled ta'awwudz asset to a temp file so just_audio can play it
  /// as a file source (just_audio doesn't play assets directly on all platforms).
  Future<File?> _getTaawwudzFile() async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/taawwudz.mp3');
      if (!await file.exists()) {
        final data = await rootBundle.load('assets/audio/taawwudz.mp3');
        await file.writeAsBytes(data.buffer.asUint8List());
      }
      return file;
    } catch (_) {
      return null;
    }
  }

  // ── Playback ───────────────────────────────────────────────────────────────

  /// Plays a range of ayahs for a ruqyah card.
  /// Prepends the ta'awwudz clip from the local asset before the ayahs.
  Future<void> playAyahRange(int surah, int fromAyah, int toAyah) async {
    try {
      final List<AudioSource> sources = [];

      // 1. Ta'awwudz from bundled asset
      final taawwudzFile = await _getTaawwudzFile();
      if (taawwudzFile != null) {
        sources.add(AudioSource.file(taawwudzFile.path));
      }

      // 2. Ayahs in range
      for (int a = fromAyah; a <= toAyah; a++) {
        final localFile = await getLocalCacheFile(surah, a);
        if (localFile != null && await localFile.exists()) {
          sources.add(AudioSource.file(localFile.path));
        } else {
          sources.add(AudioSource.uri(Uri.parse(_cdnUrl(surah, a, _reciterId))));
        }
      }

      final playlist = ConcatenatingAudioSource(children: sources);
      await _player.setAudioSource(playlist);
      await _player.play();
    } catch (_) {
      // Fallback: skip ta'awwudz, use alt URLs
      try {
        final List<AudioSource> sources = [];
        for (int a = fromAyah; a <= toAyah; a++) {
          final localFile = await getLocalCacheFile(surah, a);
          if (localFile != null && await localFile.exists()) {
            sources.add(AudioSource.file(localFile.path));
          } else {
            sources.add(AudioSource.uri(Uri.parse(_altUrl(surah, a))));
          }
        }
        final playlist = ConcatenatingAudioSource(children: sources);
        await _player.setAudioSource(playlist);
        await _player.play();
      } catch (_) {}
    }
  }

  // ── Cache ──────────────────────────────────────────────────────────────────

  Future<File?> getLocalCacheFile(int surah, int ayah) async {
    try {
      final s = surah.toString().padLeft(3, '0');
      final a = ayah.toString().padLeft(3, '0');
      final dir = await getApplicationSupportDirectory();
      final audioDir = Directory('${dir.path}/audio_cache/$_reciterId');
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }
      return File('${audioDir.path}/$s$a.mp3');
    } catch (_) {
      return null;
    }
  }

  Future<void> downloadRange(
    int surah,
    int fromAyah,
    int toAyah, {
    void Function(double)? onProgress,
  }) async {
    final client = http.Client();
    final total = toAyah - fromAyah + 1;
    int done = 0;

    for (int a = fromAyah; a <= toAyah; a++) {
      final localFile = await getLocalCacheFile(surah, a);
      if (localFile == null) continue;

      if (await localFile.exists() && await localFile.length() > 1000) {
        done++;
        onProgress?.call(done / total);
        continue;
      }

      try {
        final url = Uri.parse(_cdnUrl(surah, a, _reciterId));
        final response =
            await client.get(url).timeout(const Duration(seconds: 15));
        if (response.statusCode == 200) {
          await localFile.writeAsBytes(response.bodyBytes);
        } else {
          final altResponse = await client
              .get(Uri.parse(_altUrl(surah, a)))
              .timeout(const Duration(seconds: 15));
          if (altResponse.statusCode == 200) {
            await localFile.writeAsBytes(altResponse.bodyBytes);
          }
        }
      } catch (_) {}

      done++;
      onProgress?.call(done / total);
    }
    client.close();
  }

  Future<bool> isRangeDownloaded(int surah, int fromAyah, int toAyah) async {
    for (int a = fromAyah; a <= toAyah; a++) {
      final localFile = await getLocalCacheFile(surah, a);
      if (localFile == null ||
          !await localFile.exists() ||
          await localFile.length() < 1000) {
        return false;
      }
    }
    return true;
  }

  // ── Controls ───────────────────────────────────────────────────────────────

  Future<void> pause() async => _player.pause();
  Future<void> resume() async => _player.play();
  Future<void> stop() async => _player.stop();
  Future<void> seekTo(Duration pos) async => _player.seek(pos);

  void dispose() => _player.dispose();
}

// ── Reciter data ───────────────────────────────────────────────────────────────

class ReciterInfo {
  final String id;
  final String name;
  final String style;
  const ReciterInfo({required this.id, required this.name, required this.style});
}

const List<ReciterInfo> kReciters = [
  ReciterInfo(id: 'ar.alafasy',          name: 'Mishary Rashid Al-Afasy',   style: 'Murattal · Clear & Soothing'),
];