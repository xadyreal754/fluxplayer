import 'package:flutter/material.dart';
import '../../data/models/track.dart';
import '../../data/services/artwork_service.dart';
import '../../state/settings_controller.dart';

/// Обложка трека (или заглушка).
class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.track,
    required this.size,
    this.shape = CoverShape.rounded,
    this.icon = Icons.music_note_rounded,
  });

  final Track? track;
  final double size;
  final CoverShape shape;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final radius = shape == CoverShape.circle ? size / 2 : size * 0.2;
    final px = size <= 80 ? 160 : (size <= 200 ? 320 : 640);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: track == null
            ? _placeholder(context)
            : FutureBuilder<ImageProvider?>(
                future: ArtworkService.instance.of(track!, size: px),
                builder: (c, snap) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: snap.data == null
                      ? KeyedSubtree(key: const ValueKey('ph'), child: _placeholder(c))
                      : Image(
                          key: ValueKey('img${track!.id}'),
                          image: snap.data!,
                          fit: BoxFit.cover,
                          width: size,
                          height: size,
                          gaplessPlayback: true,
                        ),
                ),
              ),
      ),
    );
  }

  Widget _placeholder(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    return ColoredBox(
      color: cs.secondaryContainer,
      child: Center(child: Icon(icon, size: size * 0.42, color: cs.onSecondaryContainer)),
    );
  }
}
