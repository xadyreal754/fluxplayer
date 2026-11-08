import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/playlist.dart';
import '../data/models/track.dart';

class PlaylistsController extends ChangeNotifier {
  PlaylistsController(this._p) {
    final raw = _p.getString('playlists');
    if (raw != null) {
      items = (jsonDecode(raw) as List).map((e) => Playlist.fromJson(e)).toList();
    }
  }

  final SharedPreferences _p;
  List<Playlist> items = [];

  static const favoritesId = 'favorites';

  void _save() {
    _p.setString('playlists', jsonEncode(items.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Playlist? byId(String id) {
    for (final p in items) {
      if (p.id == id) return p;
    }
    return null;
  }

  Playlist create(String name) {
    final p = Playlist(id: DateTime.now().microsecondsSinceEpoch.toString(), name: name.trim());
    items.add(p);
    _save();
    return p;
  }

  void delete(String id) {
    items.removeWhere((p) => p.id == id);
    _save();
  }

  void rename(String id, String name) {
    byId(id)?.name = name.trim();
    _save();
  }

  void addTracks(String id, Iterable<int> ids) {
    final p = byId(id);
    if (p == null) return;
    for (final t in ids) {
      if (!p.trackIds.contains(t)) p.trackIds.add(t);
    }
    _save();
  }

  void removeTrack(String id, int trackId) {
    byId(id)?.trackIds.remove(trackId);
    _save();
  }

  void reorder(String id, int oldIndex, int newIndex) {
    final p = byId(id);
    if (p == null) return;
    final t = p.trackIds.removeAt(oldIndex);
    p.trackIds.insert(newIndex, t);
    _save();
  }

  bool isFavorite(int trackId) => byId(favoritesId)?.trackIds.contains(trackId) ?? false;

  /// «Избранное» создаётся автоматически при первом добавлении.
  void toggleFavorite(Track t) {
    var fav = byId(favoritesId);
    if (fav == null) {
      fav = Playlist(id: favoritesId, name: 'Избранное', isFavorites: true);
      items.insert(0, fav);
    }
    fav.trackIds.contains(t.id) ? fav.trackIds.remove(t.id) : fav.trackIds.add(t.id);
    _save();
  }
}
