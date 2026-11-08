import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../state/player_controller.dart';
import '../../state/settings_controller.dart';
import '../screens/player_page.dart';
import 'artwork.dart';

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerController>();
    final shape = context.select<SettingsController, CoverShape>((s) => s.miniCover);
    final cs = Theme.of(context).colorScheme;
    final t = p.current;

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: t == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(PlayerPage.route()),
                onHorizontalDragUpdate: (d) => setState(() => _dx += d.delta.dx),
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (_dx < -60 || v < -500) {
                    p.next(); // свайп влево → следующий
                  } else if (_dx > 60 || v > 500) {
                    p.previous(); // свайп вправо → прошлый
                  }
                  setState(() => _dx = 0);
                },
                child: AnimatedContainer(
                  duration: _dx == 0 ? const Duration(milliseconds: 250) : Duration.zero,
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.translationValues(_dx * 0.45, 0, 0),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                      child: Row(children: [
                        TrackArtwork(track: t, size: 46, shape: shape),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: Column(
                              key: ValueKey(t.id),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                Text(t.artistText(context),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: p.toggle,
                          iconSize: 30,
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                            child: Icon(p.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                key: ValueKey(p.playing)),
                          ),
                        ),
                      ]),
                    ),
                    StreamBuilder<Duration>(
                      stream: p.player.positionStream,
                      builder: (_, snap) {
                        final pos = snap.data?.inMilliseconds ?? 0;
                        final total = (p.player.duration ?? t.duration).inMilliseconds;
                        return LinearProgressIndicator(
                          value: total == 0 ? 0.0 : (pos / total).clamp(0.0, 1.0),
                          minHeight: 3,
                          backgroundColor: Colors.transparent,
                        );
                      },
                    ),
                  ]),
                ),
              ),
            ),
    );
  }
}
