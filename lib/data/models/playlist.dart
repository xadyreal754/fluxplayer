class Playlist {
  final String id;
  String name;
  List<int> trackIds;
  final bool isFavorites;

  Playlist({required this.id, required this.name, List<int>? trackIds, this.isFavorites = false})
      : trackIds = trackIds ?? [];

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'tracks': trackIds, 'fav': isFavorites};

  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(
        id: j['id'] as String,
        name: j['name'] as String,
        trackIds: (j['tracks'] as List).cast<int>(),
        isFavorites: j['fav'] == true,
      );
}
