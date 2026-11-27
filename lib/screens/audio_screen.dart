// lib/screens/audio_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../app_theme.dart';
import '../data/app_data.dart';
import '../services/audio_service.dart';
import '../services/preferences_service.dart';

class AudioScreen extends StatefulWidget {
  final String themeStr;
  final String fontSize;
  final void Function(String) onThemeChange;
  final void Function(String) onFontChange;

  const AudioScreen({
    super.key,
    required this.themeStr,
    required this.onThemeChange,
    required this.onFontChange,
    required this.fontSize,
  });

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen> {
  final _audio = AudioService.instance;

  // Tidak lagi membuat ScrollController sendiri. AudioScreen adalah salah
  // satu tab di dalam NestedScrollView (lihat AyatScreen), jadi supaya
  // scroll di tab ini ikut mengoordinasikan collapse/auto-hide topbar sama
  // seperti tab lain, kita pakai PrimaryScrollController yang sama-sama
  // dipakai semua tab, bukan controller privat.
  ScrollController? _scrollController;

  int _track = 0;
  bool _playing = false;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;
  String _status = 'Tap play to start';
  String _reciterId = 'ar.alafasy';
  String _reciterName = 'Mishary Rashid Al-Afasy';
  bool _loop = false;
  bool _showStickyPlayer = false;

  bool _isLoading = false;   // blokir tombol next/prev/tile saat ganti track
  bool _isBuffering = false; // tampilkan spinner di play button saat network fetch
  bool _isPrepared = false;
  bool _isDisposed = false;

  static const double _heroHeight = 280.0;

  @override
  void initState() {
    super.initState();
    _track = PreferencesService.instance.lastAudioTrack;
    _reciterId = PreferencesService.instance.reciter;
    _reciterName = kReciters
        .firstWhere((r) => r.id == _reciterId, orElse: () => kReciters[0])
        .name;
    _loop = _audio.isLoopMode;
    _listenStreams();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ambil PrimaryScrollController yang sama dengan yang dipakai
    // NestedScrollView di AyatScreen, supaya auto-hide topbar konsisten
    // dengan tab Ayat / Terjemah / Tentang.
    final primary = PrimaryScrollController.maybeOf(context);
    if (primary != _scrollController) {
      _scrollController?.removeListener(_onScroll);
      _scrollController = primary;
      _scrollController?.addListener(_onScroll);
      // Cek posisi awal (mis. saat pindah tab lalu balik lagi ke Audio).
      _onScroll();
    }
  }

  void _onScroll() {
    final offset = _scrollController?.hasClients == true
        ? _scrollController!.offset
        : 0.0;
    final shouldShow = offset > _heroHeight;
    if (shouldShow != _showStickyPlayer) {
      setState(() => _showStickyPlayer = shouldShow);
    }
  }

  void _listenStreams() {
    // Position stream
    _audio.positionStream.listen((p) {
      if (_isDisposed || !mounted) return;
      setState(() => _pos = p);
    });

    // Duration stream
    _audio.durationStream.listen((d) {
      if (_isDisposed || !mounted) return;
      setState(() => _dur = d ?? Duration.zero);
    });

    // Player state stream - update _playing and automatically go to next track
    _audio.playerStateStream.listen((state) {
      if (_isDisposed || !mounted) return;

      setState(() {
        _playing = state.playing;
      });

      if (state.processingState == ProcessingState.completed) {
        if (_loop) {
          _audio.seekTo(Duration.zero);
          _audio.resume();
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!_isDisposed && mounted) {
              _nextTrack();
            }
          });
        }
      }
    });
  }

  ThemeColors get tc => ThemeColors(widget.themeStr);

  Future<void> _playTrack(int idx) async {
    if (_isDisposed) return;
    if (idx < 0 || idx >= kRuqyah.length) return;

    setState(() {
      _isLoading = true;
      _track = idx;
      _status = 'Loading...';
      _pos = Duration.zero;
      _dur = Duration.zero;
      _isPrepared = false;
    });

    await _audio.stop();

    final item = kRuqyah[idx];
    final surah = item['surah'] as int;
    final fromAyah = item['from'] as int;
    final toAyah = item['to'] as int;
    final isCached = await _audio.isRangeDownloaded(surah, fromAyah, toAyah);

    setState(() {
      _isBuffering = !isCached;
      _status = isCached ? '' : 'Loading...';
    });

    PreferencesService.instance.saveAudioTrack(idx);
    _audio.setReciter(_reciterId);

    try {
      await _audio.playAyahRange(surah, fromAyah, toAyah);

      if (mounted && !_isDisposed) {
        setState(() {
          _status = '';
          _isLoading = false;
          _isBuffering = false;
          _isPrepared = true;
          _dur = _audio.duration;
        });
      }
    } catch (e) {
      if (mounted && !_isDisposed) {
        setState(() {
          _status = 'Audio unavailable. Please try again.';
          _isLoading = false;
          _isBuffering = false;
          _isPrepared = false;
        });
      }
      debugPrint('Error playing audio: $e');
    }
  }

  Future<void> _togglePlay() async {
    if (_isDisposed) return;

    try {
      if (_playing) {
        await _audio.pause();
      } else {
        if (_isPrepared && _dur > Duration.zero) {
          await _audio.resume();
        } else {
          await _playTrack(_track);
        }
      }
    } catch (e) {
      debugPrint('Toggle play error: $e');
      if (mounted) {
        setState(() {
          _status = 'Error playing audio';
          _isLoading = false;
        });
      }
    }
  }

  void _nextTrack() {
    if (_isDisposed) return;
    final nextIndex = (_track + 1) % kRuqyah.length;
    _playTrack(nextIndex);
  }

  void _prevTrack() {
    if (_isDisposed) return;
    final prevIndex = (_track - 1 + kRuqyah.length) % kRuqyah.length;
    _playTrack(prevIndex);
  }

  String _fmtTime(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _showReciterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: tc.bg1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReciterSheet(
        tc: tc,
        currentId: _reciterId,
        onSelect: (id, name) {
          setState(() {
            _reciterId = id;
            _reciterName = name;
          });
          PreferencesService.instance.saveReciter(id);
          _audio.setReciter(id);
          Navigator.pop(context);
          _playTrack(_track);
        },
      ),
    );
  }

  bool _downloadingAll = false;
  double _downloadAllProgress = 0.0;

  Future<void> _downloadAllTracks() async {
    if (_downloadingAll || _isDisposed) return;
    setState(() {
      _downloadingAll = true;
      _downloadAllProgress = 0.0;
    });

    final total = kRuqyah.length;
    for (int i = 0; i < total; i++) {
      final item = kRuqyah[i];
      final surah = item['surah'] as int;
      final from = item['from'] as int;
      final to = item['to'] as int;
      await _audio.downloadRange(surah, from, to, onProgress: (p) {});
      if (!mounted || _isDisposed) return;
      setState(() => _downloadAllProgress = (i + 1) / total);
    }

    if (mounted && !_isDisposed) {
      setState(() => _downloadingAll = false);
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All Ruqyah audio downloaded for offline use.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _audio.stop();
    // Jangan dispose() controller ini — dia milik NestedScrollView di
    // AyatScreen (dipinjam lewat PrimaryScrollController), bukan milik
    // AudioScreen. Cukup lepas listener saja.
    _scrollController?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = kRuqyah[_track];
    final progress = _dur.inMilliseconds > 0
        ? (_pos.inMilliseconds / _dur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    // Label status bar
    String badgeLabel;
    if (_isLoading) {
      badgeLabel = 'LOADING...';
    } else if (_playing) {
      badgeLabel = 'NOW PLAYING';
    } else if (_isPrepared) {
      badgeLabel = 'PAUSED';
    } else {
      badgeLabel = 'TAP PLAY TO START';
    }

    return Container(
      color: tc.bg1,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tc.bg2, tc.bg1],
              ),
            ),
          ),

          CustomScrollView(
            // Tidak diberi `controller` eksplisit lagi — biarkan
            // CustomScrollView otomatis mengambil PrimaryScrollController
            // dari context (yang sama dipakai NestedScrollView di
            // AyatScreen), sama seperti ListView di tab-tab lain.
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    // Topbar dihapus di sini — AudioScreen sekarang tampil
                    // sebagai salah satu tab di dalam AyatScreen, yang
                    // sudah punya topbar sendiri di atasnya. Beri sedikit
                    // jarak napas di atas Player Hero sebagai gantinya.
                    const SizedBox(height: 12),

                    // ─── Player Hero ─────────────────────────────────────────
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            tc.primary.withOpacity(0.15),
                            tc.primary.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: tc.bd.withOpacity(0.7),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _playing
                                  ? tc.primary.withOpacity(0.15)
                                  : tc.bd.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              badgeLabel,
                              style: TextStyle(
                                color: _playing ? tc.primary : tc.tx2,
                                fontSize: 9,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Text(
                            item['name'],
                            style: TextStyle(
                              color: tc.tx1,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),

                          Text(
                            item['ref'],
                            style: TextStyle(color: tc.tx2, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),

                          // Progress bar
                          SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 8),
                              overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 16),
                              activeTrackColor: tc.primary,
                              inactiveTrackColor: tc.bd,
                              thumbColor: tc.primary,
                            ),
                            child: Slider(
                              value: progress,
                              onChanged: _dur > Duration.zero
                                  ? (v) {
                                      final newPos = Duration(
                                          milliseconds:
                                              (_dur.inMilliseconds * v)
                                                  .round());
                                      _audio.seekTo(newPos);
                                    }
                                  : null,
                            ),
                          ),

                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _fmtTime(_pos),
                                  style: TextStyle(
                                    color: tc.tx3,
                                    fontSize: 11,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                                Text(
                                  _fmtTime(_dur),
                                  style: TextStyle(
                                    color: tc.tx3,
                                    fontSize: 11,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Loop
                              IconButton(
                                icon: Icon(
                                  _loop
                                      ? Icons.repeat_one
                                      : Icons.repeat,
                                  color:
                                      _loop ? tc.primary : tc.tx2,
                                  size: 24,
                                ),
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        final newVal = !_loop;
                                        setState(() => _loop = newVal);
                                        _audio.setLoopMode(newVal);
                                        HapticFeedback.lightImpact();
                                      },
                                tooltip: 'Loop verse',
                              ),
                              const SizedBox(width: 8),

                              // Prev
                              IconButton(
                                icon: Icon(Icons.skip_previous,
                                    color: _isLoading
                                        ? tc.tx3
                                        : tc.tx1,
                                    size: 32),
                                onPressed: _isLoading ? null : _prevTrack,
                                tooltip: 'Previous track',
                              ),
                              const SizedBox(width: 12),

                              // Play/Pause button
                              GestureDetector(
                                onTap: _isBuffering ? null : _togglePlay,
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        tc.primaryBg,
                                        tc.primaryBg.withOpacity(0.75),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            tc.primary.withOpacity(0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    // Spinner HANYA saat network buffering (bukan cached)
                                    child: _isBuffering
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Icon(
                                            _playing
                                                ? Icons.pause
                                                : Icons.play_arrow,
                                            color: Colors.white,
                                            size: 30,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Next
                              IconButton(
                                icon: Icon(Icons.skip_next,
                                    color: _isLoading
                                        ? tc.tx3
                                        : tc.tx1,
                                    size: 32),
                                onPressed: _isLoading ? null : _nextTrack,
                                tooltip: 'Next track',
                              ),
                              const SizedBox(width: 8),
                            ],
                          ),

                          if (_status.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _status,
                                style: TextStyle(
                                  color: tc.tx2,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),

                          // Reciter selector
                          GestureDetector(
                            onTap: _showReciterSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: tc.bg2,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.mic,
                                      color: tc.tx2, size: 16),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Reciter: ',
                                    style: TextStyle(
                                        color: tc.tx2, fontSize: 12),
                                  ),
                                  Text(
                                    _reciterName,
                                    style: TextStyle(
                                      color: tc.tx1,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.expand_more,
                                      color: tc.tx2, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Download all bar
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: tc.bg2,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: tc.bd.withOpacity(0.6),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.offline_bolt,
                                  color: tc.primary, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                _downloadingAll
                                    ? 'Downloading... ${(_downloadAllProgress * 100).round()}%'
                                    : 'Offline Playback',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: tc.tx1,
                                ),
                              ),
                            ],
                          ),
                          if (_downloadingAll)
                            SizedBox(
                              width: 100,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: _downloadAllProgress,
                                  minHeight: 6,
                                  color: tc.primary,
                                  backgroundColor: tc.bd,
                                ),
                              ),
                            )
                          else
                            TextButton.icon(
                              onPressed: _downloadAllTracks,
                              icon: Icon(Icons.download_for_offline,
                                  color: tc.primary, size: 18),
                              label: Text(
                                'Download All',
                                style: TextStyle(
                                  color: tc.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                backgroundColor:
                                    tc.primary.withOpacity(0.1),
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(8)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),

              // Track list
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 4),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final it = kRuqyah[i];
                      final isPlaying = i == _track && _playing;
                      final isCurrent = i == _track;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _AudioItemTile(
                          index: i,
                          item: it,
                          tc: tc,
                          isPlaying: isPlaying,
                          isCurrent: isCurrent,
                          isLoading: _isLoading && isCurrent,
                          audio: _audio,
                          onTap: () => _playTrack(i),
                        ),
                      );
                    },
                    childCount: kRuqyah.length,
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          ),

          // Sticky mini player
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            top: _showStickyPlayer ? 0 : -80,
            left: 0,
            right: 0,
            child: _StickyMiniPlayer(
              tc: tc,
              trackName: item['name'],
              playing: _playing,
              isLoading: _isBuffering,
              onToggle: _togglePlay,
              onPrev: _prevTrack,
              onNext: _nextTrack,
              progress: progress,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sticky Mini Player ───────────────────────────────────────────────────────

class _StickyMiniPlayer extends StatelessWidget {
  final ThemeColors tc;
  final String trackName;
  final bool playing;
  final bool isLoading;
  final VoidCallback onToggle;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final double progress;

  const _StickyMiniPlayer({
    required this.tc,
    required this.trackName,
    required this.playing,
    required this.isLoading,
    required this.onToggle,
    required this.onPrev,
    required this.onNext,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      shadowColor: Colors.black.withOpacity(0.2),
      color: tc.bg2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: playing ? tc.primary : tc.tx3,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    trackName,
                    style: TextStyle(
                      color: tc.tx1,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: isLoading ? null : onPrev,
                  child: Icon(Icons.skip_previous,
                      color: isLoading ? tc.tx3 : tc.tx1, size: 24),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: isLoading ? null : onToggle,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [tc.primaryBg, tc.primaryBg.withOpacity(0.75)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              playing ? Icons.pause : Icons.play_arrow,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: isLoading ? null : onNext,
                  child: Icon(Icons.skip_next,
                      color: isLoading ? tc.tx3 : tc.tx1, size: 24),
                ),
              ],
            ),
          ),
          LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 2,
            color: tc.primary,
            backgroundColor: tc.bd.withOpacity(0.3),
          ),
        ],
      ),
    );
  }
}

// ─── Reciter Sheet ────────────────────────────────────────────────────────────

class _ReciterSheet extends StatelessWidget {
  final ThemeColors tc;
  final String currentId;
  final void Function(String id, String name) onSelect;

  const _ReciterSheet({
    required this.tc,
    required this.currentId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Select Reciter',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: tc.tx1,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: tc.tx2, size: 20),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        ...kReciters.map((r) => ListTile(
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: r.id == currentId
                    ? tc.primary.withOpacity(0.15)
                    : tc.bg2,
                child: Icon(
                  Icons.mic,
                  color: r.id == currentId ? tc.primary : tc.tx2,
                  size: 18,
                ),
              ),
              onTap: () => onSelect(r.id, r.name),
              title: Text(
                r.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: r.id == currentId ? tc.primary : tc.tx1,
                ),
              ),
              subtitle: Text(
                r.style,
                style: TextStyle(fontSize: 11, color: tc.tx3),
              ),
              tileColor:
                  r.id == currentId ? tc.primary.withOpacity(0.05) : null,
              trailing: r.id == currentId
                  ? Icon(Icons.check_circle_rounded,
                      color: tc.primary, size: 22)
                  : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            )),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ─── Track Tile ───────────────────────────────────────────────────────────────

class _AudioItemTile extends StatefulWidget {
  final int index;
  final Map<String, dynamic> item;
  final ThemeColors tc;
  final bool isPlaying;
  final bool isCurrent;
  final bool isLoading;
  final AudioService audio;
  final VoidCallback onTap;

  const _AudioItemTile({
    required this.index,
    required this.item,
    required this.tc,
    required this.isPlaying,
    required this.isCurrent,
    required this.isLoading,
    required this.audio,
    required this.onTap,
  });

  @override
  State<_AudioItemTile> createState() => _AudioItemTileState();
}

class _AudioItemTileState extends State<_AudioItemTile> {
  bool _downloaded = false;
  bool _downloading = false;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _checkDownloaded();
  }

  @override
  void didUpdateWidget(_AudioItemTile old) {
    super.didUpdateWidget(old);
    if (widget.index != old.index) {
      _checkDownloaded();
    }
  }

  Future<void> _checkDownloaded() async {
    final surah = widget.item['surah'] as int;
    final from = widget.item['from'] as int;
    final to = widget.item['to'] as int;
    final isDown = await widget.audio.isRangeDownloaded(surah, from, to);
    if (mounted) setState(() => _downloaded = isDown);
  }

  Future<void> _startDownload() async {
    if (_downloading || _downloaded) return;
    setState(() {
      _downloading = true;
      _progress = 0.0;
    });
    final surah = widget.item['surah'] as int;
    final from = widget.item['from'] as int;
    final to = widget.item['to'] as int;
    await widget.audio.downloadRange(surah, from, to, onProgress: (p) {
      if (mounted) setState(() => _progress = p);
    });
    if (mounted) {
      setState(() {
        _downloading = false;
        _downloaded = true;
      });
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('"${widget.item['name']}" saved for offline playback.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = widget.tc;
    final isCurrent = widget.isCurrent;
    final isPlaying = widget.isPlaying;
    final isLoading = widget.isLoading;
    final it = widget.item;
    final i = widget.index;

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isCurrent ? tc.primary.withOpacity(0.05) : tc.bg1,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCurrent ? tc.primary : tc.bd.withOpacity(0.7),
            width: isCurrent ? 1.5 : 1,
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: tc.primary.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Index / playing indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: isCurrent
                        ? LinearGradient(
                            colors: [
                              tc.primaryBg,
                              tc.primaryBg.withOpacity(0.75)
                            ],
                          )
                        : null,
                    color: isCurrent ? null : tc.bg2,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : isPlaying
                            ? Icon(Icons.volume_up,
                                size: 18, color: Colors.white)
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isCurrent
                                      ? Colors.white
                                      : tc.tx2,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        it['name'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isCurrent
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isCurrent ? tc.primary : tc.tx1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        it['ref'],
                        style: TextStyle(
                          fontSize: 11,
                          color: isCurrent
                              ? tc.primary.withOpacity(0.7)
                              : tc.tx2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Download status
                if (_downloading)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      value: _progress,
                      strokeWidth: 2.0,
                      color: tc.primary,
                    ),
                  )
                else if (_downloaded)
                  Icon(Icons.offline_pin, color: tc.primary, size: 20)
                else
                  IconButton(
                    icon: Icon(Icons.download_for_offline_outlined,
                        color: tc.tx3, size: 20),
                    onPressed: _startDownload,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                const SizedBox(width: 8),
                Icon(
                  isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                  color: isCurrent ? tc.primary : tc.tx3,
                  size: 28,
                ),
              ],
            ),
            if (_downloading) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 3,
                  color: tc.primary,
                  backgroundColor: tc.bd,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}