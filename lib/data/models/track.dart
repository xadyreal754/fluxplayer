class Track {
  final int id;
  final String path;
  final int albumId;
  final int durationMs;
  final String title;
  final String artist; // '' если неизвестен
  final String? customCover;

  const Track({
    required this.id,
    required this.path,
    required this.albumId,
    required this.durationMs,
    required this.title,
    required this.artist,
    this.customCover,
  });

  Duration get duration => Duration(milliseconds: durationMs);

  Track copyWith({String? title, String? artist, String? customCover}) => Track(
        id: id,
        path: path,
        albumId: albumId,
        durationMs: durationMs,
        title: title ?? this.title,
        artist: artist ?? this.artist,
        customCover: customCover ?? this.customCover,
      );
}
