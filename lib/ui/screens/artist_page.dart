import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../widgets/track_tile.dart';

class ArtistPage extends StatelessWidget {
  const ArtistPage({super.key, required this.artist});
  final String artist;

  @override
  Widget build(BuildContext context) {
    final tracks = context.watch<LibraryController>().byArtist(artist);
    final player = context.read<PlayerController>();
    return Scaffold(
      appBar: AppBar(title: Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => player.playTracks(tracks),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(context.tr('play')),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () => player.playTracks(tracks, shuffle: true),
              icon: const Icon(Icons.shuffle_rounded),
            ),
          ]),
        ),
        for (var i = 0; i < tracks.length; i++)
          TrackTile(track: tracks[i], onTap: () => player.playTracks(tracks, index: i)),
      ]),
    );
  }
}
