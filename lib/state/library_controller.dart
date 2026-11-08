import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/track.dart';
import 'settings_controller.dart';

class LibraryController extends ChangeNotifier {
  LibraryController(this._p, this._settings) {
    final raw = _p.getString('track_edits');
    if (raw != null) {
      (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) => _edits[k] = Map<String, dynamic>.from(v));
    }
  }

  final SharedPreferences _p;
  final SettingsController _settings;
  final _query = OnAudioQuery();
  final Map<String, Map<String, dynamic>> _edits = {};

  List<Track> tracks = [];
  Map<int, Track> _byId = {};
  bool loading = false;
  bool permissionDenied = false;

  Track? byId(int id) => _byId[id];

  int artistCount(String artist) =>
      artist.isEmpty ? 0 : tracks.where((t) => t.artist == artist).length;

  List<Track> byArtist(String artist) => tracks.where((t) => t.artist == artist).toList();

  Future<bool> _ensurePermission() async {
    await Permission.notification.request();
    if ((await Permission.audio.request()).isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final ok = await _ensurePermission();
    permissionDenied = !ok;
    if (ok) {
      try {
        final songs = await _query.querySongs(
          sortType: SongSortType.TITLE,
          orderType: OrderType.ASC_OR_SMALLER,
          uriType: UriType.EXTERNAL,
          ignoreCase: true,
        );
        final folder = _settings.musicFolder;
        final list = <Track>[];
        for (final s in songs) {
          if ((s.duration ?? 0) < 5000) continue; // пропускаем рингтоны/звуки
          if (folder != null && !s.data.startsWith(folder)) continue;
          final e = _edits['${s.id}'];
          final rawArtist = s.artist;
          list.add(Track(
            id: s.id,
            path: s.data,
            albumId: s.albumId ?? 0,
            durationMs: s.duration ?? 0,
            title: (e?['title'] as String?) ?? s.title,
            artist: (e?['artist'] as String?) ??
                ((rawArtist == null || rawArtist == '<unknown>') ? '' : rawArtist),
            customCover: e?['cover'] as String?,
          ));
        }
        tracks = list;
        _byId = {for (final t in list) t.id: t};
      } catch (e) {
        debugPrint('scan error: $e');
      }
    }
    loading = false;
    notifyListeners();
  }

  /// Сохраняет правки названия/артиста/обложки.
  Future<void> saveEdit(Track t, {required String title, required String artist, String? coverSource}) async {
    String? cover = t.customCover;
    if (coverSource != null && coverSource != t.customCover) {
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/covers');
      await dir.create(recursive: true);
      final dest = '${dir.path}/${t.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(coverSource).copy(dest);
      cover = dest;
    }
    _edits['${t.id}'] = {'title': title, 'artist': artist, if (cover != null) 'cover': cover};
    await _p.setString('track_edits', jsonEncode(_edits));
    final nt = t.copyWith(title: title, artist: artist, customCover: cover);
    tracks = [for (final x in tracks) x.id == t.id ? nt : x];
    _byId[t.id] = nt;
    notifyListeners();
  }
}
