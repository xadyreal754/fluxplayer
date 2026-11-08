import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../data/models/playlist.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../../state/playlists_controller.dart';
import '../../state/settings_controller.dart';
import '../widgets/artwork.dart';
import '../widgets/dialogs.dart';
import 'playlist_page.dart';

class PlaylistsPage extends StatelessWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pls = context.watch<PlaylistsController>();
    final grid = context.select<SettingsController, bool>((s) => s.playlistGrid);
    final settings = context.read<SettingsController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('playlists')),
        actions: [
          IconButton(
            tooltip: grid ? 'List' : 'Grid',
            icon: Icon(grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
            onPressed: () => settings.setPlaylistGrid(!grid),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () async {
              final name = await showNameDialog(context);
              if (name != null) pls.create(name);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: pls.items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Text(context.tr('playlists_empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 16)),
              ),
            )
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: grid
                  ? GridView.builder(
                      key: const ValueKey('grid'),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.82,
                      ),
                      itemCount: pls.items.length,
                      itemBuilder: (_, i) => _GridTile(pls.items[i]),
                    )
                  : ListView.builder(
                      key: const ValueKey('list'),
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: pls.items.length,
                      itemBuilder: (_, i) => _ListTile(pls.items[i]),
                    ),
            ),
    );
  }
}

void _open(BuildContext c, Playlist p) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => PlaylistPage(playlistId: p.id)));

class _GridTile extends StatelessWidget {
  const _GridTile(this.pl);
  final Playlist pl;

  @override
  Widget build(BuildContext context) {
    final lib = context.read<LibraryController>();
    final first = pl.trackIds.isEmpty ? null : lib.byId(pl.trackIds.first);
    return GestureDetector(
      onTap: () => _open(context, pl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) => Stack(children: [
              TrackArtwork(track: first, size: min(box.maxWidth, box.maxHeight), icon: Icons.queue_music_rounded),
              Positioned(
                left: 8,
                bottom: 8,
                child: IconButton.filled(
                  onPressed: () {
                    final tracks = [for (final id in pl.trackIds) if (lib.byId(id) != null) lib.byId(id)!];
                    context.read<PlayerController>().playTracks(tracks);
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(pl.displayName(context),
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        Text(context.tracksCount(pl.trackIds.length),
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

class _ListTile extends StatelessWidget {
  const _ListTile(this.pl);
  final Playlist pl;

  @override
  Widget build(BuildContext context) {
    final lib = context.read<LibraryController>();
    final first = pl.trackIds.isEmpty ? null : lib.byId(pl.trackIds.first);
    return ListTile(
      onTap: () => _open(context, pl),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: TrackArtwork(track: first, size: 60, icon: Icons.queue_music_rounded),
      title: Text(pl.displayName(context),
          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(context.tracksCount(pl.trackIds.length)),
    );
  }
}
