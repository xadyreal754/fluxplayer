import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../data/models/track.dart';
import '../../data/services/artwork_service.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../../state/playlists_controller.dart';
import '../widgets/artwork.dart';
import '../widgets/dialogs.dart';
import '../widgets/track_tile.dart';

class PlaylistPage extends StatefulWidget {
  const PlaylistPage({super.key, required this.playlistId});
  final String playlistId;

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  bool _reorder = false;

  @override
  Widget build(BuildContext context) {
    final pls = context.watch<PlaylistsController>();
    final lib = context.watch<LibraryController>();
    final player = context.read<PlayerController>();
    final cs = Theme.of(context).colorScheme;
    final pl = pls.byId(widget.playlistId);
    if (pl == null) return const Scaffold();

    final tracks = <Track>[for (final id in pl.trackIds) if (lib.byId(id) != null) lib.byId(id)!];
    final total = Duration(milliseconds: tracks.fold(0, (a, t) => a + t.durationMs));
    final first = tracks.isEmpty ? null : tracks.first;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        actions: [
          if (_reorder)
            TextButton(onPressed: () => setState(() => _reorder = false), child: Text(context.tr('done'))),
        ],
      ),
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          // ClipRect: размытие не должно выходить за границы шапки и закрашивать треки ниже
          child: ClipRect(
            child: Stack(children: [
              // размытый фон из той же обложки
              Positioned.fill(
                child: ClipRect(
                  child: Stack(fit: StackFit.expand, children: [
                    if (first != null)
                      FutureBuilder<ImageProvider?>(
                        future: ArtworkService.instance.of(first, size: 300),
                        builder: (_, s) => s.data == null
                            ? ColoredBox(color: cs.primaryContainer)
                            : ImageFiltered(
                                imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36, tileMode: TileMode.mirror),
                                child: Image(image: s.data!, fit: BoxFit.cover),
                              ),
                      )
                    else
                      ColoredBox(color: cs.primaryContainer),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [cs.surface.withAlpha(60), cs.surface],
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 64, 24, 20),
                child: Column(children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 30, offset: const Offset(0, 12))],
                    ),
                    child: TrackArtwork(track: first, size: 220, icon: Icons.queue_music_rounded),
                  ),
                  const SizedBox(height: 20),
                  Text(pl.displayName(context),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('${context.tracksCount(tracks.length)} · ${context.durationText(total)}',
                      style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: FilledButton.icon(
                          onPressed: tracks.isEmpty ? null : () => player.playTracks(tracks, shuffle: false),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(context.tr('play')),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: IconButton.filledTonal(
                        onPressed: tracks.isEmpty ? null : () => player.playTracks(tracks, shuffle: true),
                        icon: const Icon(Icons.shuffle_rounded),
                      ),
                    ),
                    const SizedBox(width: 10),
                    PopupMenuButton<String>(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      onSelected: (v) => _onMenu(v, pl.id, tracks),
                      itemBuilder: (_) => [
                        if (!pl.isFavorites) PopupMenuItem(value: 'del', child: Text(context.tr('delete_playlist'))),
                        if (!pl.isFavorites) PopupMenuItem(value: 'rename', child: Text(context.tr('rename'))),
                        PopupMenuItem(value: 'reorder', child: Text(context.tr('reorder'))),
                        PopupMenuItem(value: 'add', child: Text(context.tr('add_track'))),
                      ],
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: cs.secondaryContainer, shape: BoxShape.circle),
                        child: Icon(Icons.menu_rounded, color: cs.onSecondaryContainer),
                      ),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
        if (tracks.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(context.tr('empty_playlist'))),
            ),
          )
        else if (_reorder)
          SliverReorderableList(
            itemCount: tracks.length,
            onReorder: (o, n) => pls.reorder(pl.id, o, n > o ? n - 1 : n),
            itemBuilder: (_, i) => Material(
              key: ValueKey(tracks[i].id),
              color: Colors.transparent,
              child: TrackTile(
                track: tracks[i],
                onTap: () {},
                trailing: ReorderableDragStartListener(
                    index: i,
                    child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle_rounded))),
              ),
            ),
          )
        else
          SliverList.builder(
            itemCount: tracks.length,
            itemBuilder: (_, i) => TrackTile(
              key: ValueKey(tracks[i].id),
              track: tracks[i],
              onTap: () => player.playTracks(tracks, index: i),
              onRemove: () => pls.removeTrack(pl.id, tracks[i].id),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ]),
    );
  }

  Future<void> _onMenu(String v, String id, List<Track> tracks) async {
    final pls = context.read<PlaylistsController>();
    final pl = pls.byId(id)!;
    switch (v) {
      case 'del':
        final ok = await showConfirm(
            context, context.tr('delete_playlist_q', {'name': pl.displayName(context)}), context.tr('delete'));
        if (ok) {
          pls.delete(id);
          if (mounted) Navigator.pop(context);
        }
      case 'rename':
        final name = await showNameDialog(context, initial: pl.name);
        if (name != null) pls.rename(id, name);
      case 'reorder':
        setState(() => _reorder = true);
      case 'add':
        await showPickTracksSheet(context, exclude: pl.trackIds.toSet(), onDone: (ids) => pls.addTracks(id, ids));
    }
  }
}
