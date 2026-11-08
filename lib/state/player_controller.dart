import 'dart:async';
import 'dart:math';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/track.dart';
import '../data/services/artwork_service.dart';
import 'library_controller.dart';
import 'settings_controller.dart';
import 'stats_controller.dart';

class ResumeState {
  ResumeState(this.tracks, this.index, this.position);
  final List<Track> tracks;
  final int index;
  final Duration position;
}

class PlayerController extends ChangeNotifier {
  PlayerController(this._p, this._settings, this._library, this._stats) {
    equalizer = AndroidEqualizer();
    player = AudioPlayer(
      handleInterruptions: false, // реакцию на уведомления/звонки решаем сами
      audioPipeline: AudioPipeline(androidAudioEffects: [equalizer]),
    );
    _init();
  }

  final SharedPreferences _p;
  final SettingsController _settings;
  final LibraryController _library;
  final StatsController _stats;

  late final AudioPlayer player;
  late final AndroidEqualizer equalizer;

  List<Track> _queue = [];
  List<Track> get queue => _queue;
  Track? current;
  int currentIndex = -1;
  bool shuffleOn = false;
  LoopMode loop = LoopMode.off;
  double speed = 1.0;
  bool get playing => player.playing;
  ResumeState? pendingResume;

  final ValueNotifier<Duration?> sleepRemaining = ValueNotifier(null);
  DateTime? _sleepEnd;

  ColorScheme? _coverLight, _coverDark;
  ColorScheme? coverScheme(Brightness b) => b == Brightness.dark ? _coverDark : _coverLight;

  // fade / duck
  double _fade = 1, _duck = 1, _lastVol = 1;
  bool _pausedByInterruption = false;

  // статистика
  int _listenedMs = 0;
  bool _counted = false;
  int _tick = 0;

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    session.interruptionEventStream.listen(_onInterruption);
    session.becomingNoisyEventStream.listen((_) => player.pause());

    player.currentIndexStream.listen(_onIndex);
    player.playerStateStream.listen((s) {
      if (!s.playing) {
        _stats.flush();
        _persistPosition();
      }
      notifyListeners();
    });
    player.loopModeStream.listen((m) {
      loop = m;
      notifyListeners();
    });
    player.shuffleModeEnabledStream.listen((v) {
      shuffleOn = v;
      notifyListeners();
    });
    player.speedStream.listen((v) {
      speed = v;
      notifyListeners();
    });
    player.createPositionStream(minPeriod: const Duration(milliseconds: 100)).listen(_onPosition);
    Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  // ---------- очередь ----------
  AudioSource _source(Track t) => AudioSource.uri(
        Uri.file(t.path),
        tag: MediaItem(
          id: '${t.id}',
          title: t.title,
          artist: t.artist.isEmpty ? null : t.artist,
          duration: t.duration,
          artUri: t.customCover != null
              ? Uri.file(t.customCover!)
              : Uri.parse('content://media/external/audio/albumart/${t.albumId}'),
        ),
      );

  Future<void> _setQueue(List<Track> tracks, int index, Duration pos, {bool? shuffle}) async {
    _queue = List.of(tracks);
    final sh = shuffle ?? shuffleOn;
    await player.setAudioSource(
      ConcatenatingAudioSource(children: tracks.map(_source).toList()),
      initialIndex: index,
      initialPosition: pos,
    );
    await player.setShuffleModeEnabled(sh);
    if (sh) await player.shuffle();
  }

  Future<void> playTracks(List<Track> tracks, {int index = 0, bool? shuffle}) async {
    if (tracks.isEmpty) return;
    final start = shuffle == true ? Random().nextInt(tracks.length) : index;
    await _setQueue(tracks, start, Duration.zero, shuffle: shuffle);
    _persistQueue();
    unawaited(player.play());
  }

  Future<void> jumpTo(int index) async {
    await player.seek(Duration.zero, index: index);
    unawaited(player.play());
  }

  void toggle() => player.playing ? player.pause() : player.play();
  void next() => player.seekToNext();
  void previous() => player.position > const Duration(seconds: 3)
      ? player.seek(Duration.zero)
      : player.seekToPrevious();

  Future<void> toggleShuffle() async {
    final v = !shuffleOn;
    await player.setShuffleModeEnabled(v);
    if (v) await player.shuffle();
  }

  void cycleLoop() => player.setLoopMode(
      {LoopMode.off: LoopMode.all, LoopMode.all: LoopMode.one, LoopMode.one: LoopMode.off}[loop]!);

  void setSpeed(double v) => player.setSpeed(double.parse(v.toStringAsFixed(2)));

  /// Треки в порядке воспроизведения (с учётом перемешивания): (индекс в очереди, трек).
  List<MapEntry<int, Track>> get orderedQueue {
    final idx = player.effectiveIndices ?? List.generate(_queue.length, (i) => i);
    return [for (final i in idx) if (i < _queue.length) MapEntry(i, _queue[i])];
  }

  Track? get nextTrack {
    final idx = player.effectiveIndices;
    if (idx == null || currentIndex < 0 || _queue.isEmpty) return null;
    final pos = idx.indexOf(currentIndex);
    if (pos >= 0 && pos + 1 < idx.length) return _queue[idx[pos + 1]];
    return loop == LoopMode.all ? _queue[idx.first] : null;
  }

  // ---------- события ----------
  void _onIndex(int? i) {
    currentIndex = i ?? -1;
    current = (i != null && i >= 0 && i < _queue.length) ? _queue[i] : null;
    _listenedMs = 0;
    _counted = false;
    _persistPosition();
    notifyListeners();
    _computeScheme(current);
  }

  Future<void> _computeScheme(Track? t) async {
    if (t == null) return;
    final img = await ArtworkService.instance.of(t, size: 200);
    if (img == null) {
      if (current?.id == t.id) {
        _coverLight = _coverDark = null;
        notifyListeners();
      }
      return;
    }
    try {
      final resized = ResizeImage(img, width: 96, height: 96);
      final l = await ColorScheme.fromImageProvider(provider: resized, brightness: Brightness.light);
      final d = await ColorScheme.fromImageProvider(provider: resized, brightness: Brightness.dark);
      if (current?.id == t.id) {
        _coverLight = l;
        _coverDark = d;
        notifyListeners();
      }
    } catch (_) {}
  }

  void _onPosition(Duration pos) {
    double fade = 1;
    if (_settings.crossfade && loop != LoopMode.one && player.playing) {
      final d = player.duration;
      if (d != null) {
        final remain = (d - pos).inMilliseconds;
        if (remain < 3000) fade = (remain / 3000).clamp(0.0, 1.0);
      }
      final inMs = pos.inMilliseconds;
      if (inMs < 2000) fade = min(fade, (inMs / 2000).clamp(0.0, 1.0));
    }
    _fade = fade;
    _applyVolume();
  }

  void _applyVolume() {
    final v = (_fade * _duck).clamp(0.0, 1.0);
    if ((v - _lastVol).abs() > 0.02 || (v == 1 && _lastVol != 1)) {
      _lastVol = v;
      player.setVolume(v);
    }
  }

  void _onInterruption(AudioInterruptionEvent e) {
    final mode = _settings.interruption;
    if (mode == InterruptionMode.none) return;
    if (e.begin) {
      if (mode == InterruptionMode.duck && e.type == AudioInterruptionType.duck) {
        _duck = 0.3;
        _applyVolume();
      } else if (player.playing) {
        _pausedByInterruption = true;
        player.pause();
      }
    } else {
      if (_duck != 1) {
        _duck = 1;
        _applyVolume();
      }
      if (_pausedByInterruption) {
        _pausedByInterruption = false;
        player.play();
      }
    }
  }

  void _onTick(Timer _) {
    _tick++;
    final t = current;
    if (player.playing && t != null) {
      _stats.addSeconds(1);
      _listenedMs += 1000;
      final threshold = min(30.0, t.durationMs / 1000 * 0.5);
      if (!_counted && _listenedMs / 1000 >= threshold) {
        _counted = true;
        _stats.addPlay();
      }
    }
    if (_tick % 5 == 0) _persistPosition();
    if (_tick % 15 == 0) _stats.flush();

    final end = _sleepEnd;
    if (end != null) {
      final left = end.difference(DateTime.now());
      if (left <= Duration.zero) {
        player.pause();
        cancelSleep();
      } else {
        sleepRemaining.value = left;
      }
    }
  }

  // ---------- таймер сна ----------
  void startSleep(Duration d) {
    _sleepEnd = DateTime.now().add(d);
    sleepRemaining.value = d;
  }

  void cancelSleep() {
    _sleepEnd = null;
    sleepRemaining.value = null;
  }

  // ---------- «последний трек» ----------
  void _persistQueue() {
    if (!_settings.resumeLast) return;
    _p.setStringList('last_queue', _queue.map((t) => '${t.id}').toList());
  }

  void _persistPosition() {
    if (!_settings.resumeLast || current == null) return;
    _p.setStringList('last_queue', _queue.map((t) => '${t.id}').toList());
    _p.setInt('last_index', currentIndex);
    _p.setInt('last_pos', player.position.inMilliseconds);
  }

  Future<void> checkResume() async {
    if (!_settings.resumeLast || current != null) return;
    final ids = _p.getStringList('last_queue');
    final index = _p.getInt('last_index') ?? 0;
    final pos = _p.getInt('last_pos') ?? 0;
    if (ids == null || ids.isEmpty) return;
    final tracks = [for (final id in ids) if (_library.byId(int.parse(id)) != null) _library.byId(int.parse(id))!];
    if (tracks.length != ids.length || index >= tracks.length) return; // очередь изменилась
    pendingResume = ResumeState(tracks, index, Duration(milliseconds: pos));
    notifyListeners();
  }

  Future<void> resume() async {
    final r = pendingResume;
    pendingResume = null;
    if (r == null) return;
    await _setQueue(r.tracks, r.index, r.position);
    unawaited(player.play());
  }

  void dismissResume() {
    pendingResume = null;
    notifyListeners();
  }
}
