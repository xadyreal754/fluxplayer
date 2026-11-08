import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models/track.dart';
import '../../state/playlists_controller.dart';
import '../../state/player_controller.dart';
import 'artwork.dart';
import 'dialogs.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({super.key, required this.track, required this.onTap, this.onRemove, this.trailing});

  final Track track;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isCurrent = context.select<PlayerController, int?>((p) => p.current?.id) == track.id;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: TrackArtwork(track: track, size: 52),
      title: Text(track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
              color: isCurrent ? cs.primary : null)),
      subtitle: Text('${track.artistText(context)} · ${fmt(track.duration)}',
          maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: trailing ??
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (v) {
              switch (v) {
                case 'pl':
                  showAddToPlaylistSheet(context, track);
                case 'fav':
                  context.read<PlaylistsController>().toggleFavorite(track);
                case 'edit':
                  showEditTrackDialog(context, track);
                case 'rm':
                  onRemove?.call();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'pl', child: Text(context.tr('add_to_playlist'))),
              PopupMenuItem(value: 'fav', child: Text(context.tr('favorites'))),
              PopupMenuItem(value: 'edit', child: Text(context.tr('edit'))),
              if (onRemove != null)
                PopupMenuItem(value: 'rm', child: Text(context.tr('remove_from_playlist'))),
            ],
          ),
    );
  }
}
