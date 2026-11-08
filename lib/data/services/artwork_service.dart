import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import '../models/track.dart';

/// Кэш обложек: пользовательская → из MediaStore.
class ArtworkService {
  ArtworkService._();
  static final instance = ArtworkService._();

  final _query = OnAudioQuery();
  final _cache = <String, Future<ImageProvider?>>{};

  Future<ImageProvider?> of(Track t, {int size = 400}) {
    if (_cache.length > 400) _cache.remove(_cache.keys.first);
    return _cache.putIfAbsent('${t.id}|${t.customCover}|$size', () async {
      final c = t.customCover;
      if (c != null && File(c).existsSync()) return FileImage(File(c));
      try {
        final bytes = await _query.queryArtwork(t.id, ArtworkType.AUDIO,
            format: ArtworkFormat.JPEG, size: size, quality: 85);
        return (bytes == null || bytes.isEmpty) ? null : MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    });
  }
}
