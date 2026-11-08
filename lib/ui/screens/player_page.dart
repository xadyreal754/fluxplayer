import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../../state/playlists_controller.dart';
import '../../state/settings_controller.dart';
import '../widgets/artwork.dart';
import '../widgets/dialogs.dart';
import '../widgets/seek_bar.dart';
import 'artist_page.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => const PlayerPage(),
        transitionsBuilder: (_, a, __, child) {
          final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
          return SlideTransition(
            position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
            child: child,
          );
        },
      );

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  bool _showQueue = false;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerController>();
    final s = context.watch<SettingsController>();
    final base = Theme.of(context);
    final cs = (s.coverAccent ? p.coverScheme(base.brightness) : null) ?? base.colorScheme;
    final track = p.current;

    return AnimatedTheme(
      duration: const Duration(milliseconds: 600),
      data: base.copyWith(colorScheme: cs, scaffoldBackgroundColor: cs.surface),
      child: Builder(builder: (context) {
        final c = Theme.of(context).colorScheme;
        return GestureDetector(
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) > 700) Navigator.of(context).maybePop();
          },
          child: Scaffold(
            body: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.primaryContainer, c.surface],
                  stops: const [0, 0.85],
                ),
              ),
              child: SafeArea(
                child: track == null
                    ? const SizedBox.shrink()
                    : Column(children: [
                        _TopBar(
                          showQueue: _showQueue,
                          onQueue: () => setState(() => _showQueue = !_showQueue),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 350),
                            switchInCurve: Curves.easeOutCubic,
                            transitionBuilder: (w, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a),
                                child: w,
                              ),
                            ),
                            child: _showQueue ? const _QueueView(key: ValueKey('q')) : const _Body(key: ValueKey('b')),
                          ),
                        ),
                      ]),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.showQueue, required this.onQueue});
  final bool showQueue;
  final VoidCallback onQueue;

  @override
  Widget build(BuildContext context) {
    final p = context.read<PlayerController>();
    final lib = context.read<LibraryController>();
    final t = p.current;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(children: [
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Center(
            child: FilledButton.tonalIcon(
              onPressed: onQueue,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(showQueue ? Icons.close_rounded : Icons.queue_music_rounded, key: ValueKey(showQueue)),
              ),
              label: Text(context.tr('queue')),
            ),
          ),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (v) {
            if (t == null) return;
            switch (v) {
              case 'artist':
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArtistPage(artist: t.artist)));
              case 'fav':
                context.read<PlaylistsController>().toggleFavorite(t);
              case 'sleep':
                showSleepTimerDialog(context);
              case 'edit':
                showEditTrackDialog(context, t);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'artist',
              enabled: t != null && lib.artistCount(t.artist) >= 2, // от 2 треков одного исполнителя
              child: Text(context.tr('go_artist')),
            ),
            PopupMenuItem(value: 'fav', child: Text(context.tr('favorites'))),
            PopupMenuItem(value: 'sleep', child: Text(context.tr('sleep_timer'))),
            PopupMenuItem(value: 'edit', child: Text(context.tr('edit'))),
          ],
        ),
      ]),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerController>();
    final s = context.watch<SettingsController>();
    final pls = context.watch<PlaylistsController>();
    final cs = Theme.of(context).colorScheme;
    final t = p.current!;
    final next = s.showNext ? p.nextTrack : null;
    final size = MediaQuery.of(context).size;
    final cover = (size.width - 64).clamp(0.0, size.height * 0.36);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(children: [
        const Spacer(flex: 2),
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -400) p.next();
            if (v > 400) p.previous();
          },
          child: AnimatedScale(
            scale: p.playing ? 1 : 0.88,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutBack,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(s.playerCover == CoverShape.circle ? cover : cover * 0.14),
                boxShadow: [BoxShadow(color: cs.primary.withAlpha(70), blurRadius: 40, offset: const Offset(0, 18))],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: TrackArtwork(key: ValueKey(t.id), track: t, size: cover, shape: s.playerCover),
              ),
            ),
          ),
        ),
        const Spacer(flex: 2),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Column(key: ValueKey(t.id), children: [
            Text(t.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(t.artistText(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant)),
            if (next != null) ...[
              const SizedBox(height: 6),
              Text(context.tr('next_up', {'title': next.title}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: cs.primary, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        _SeekSection(seed: t.id),
        const SizedBox(height: 8),
        const _Controls(),
        const Spacer(flex: 1),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(
            iconSize: 28,
            onPressed: () => pls.toggleFavorite(t),
            icon: Icon(pls.isFavorite(t.id) ? Icons.star_rounded : Icons.star_outline_rounded,
                color: pls.isFavorite(t.id) ? cs.primary : null),
          ),
          TextButton.icon(
            onPressed: () => showSpeedSheet(context),
            icon: const Icon(Icons.speed_rounded),
            label: Text('${p.speed.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')}x'),
          ),
          IconButton(iconSize: 28, onPressed: () => showEqualizerSheet(context), icon: const Icon(Icons.equalizer_rounded)),
        ]),
        const SizedBox(height: 8),
      ]),
    );
  }
}

class _SeekSection extends StatefulWidget {
  const _SeekSection({required this.seed});
  final int seed;

  @override
  State<_SeekSection> createState() => _SeekSectionState();
}

class _SeekSectionState extends State<_SeekSection> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerController>();
    final style = context.select<SettingsController, SliderStyle>((s) => s.sliderStyle);
    final cs = Theme.of(context).colorScheme;
    final dur = p.player.duration ?? p.current!.duration;
    final ms = dur.inMilliseconds == 0 ? 1 : dur.inMilliseconds;

    return StreamBuilder<Duration>(
      stream: p.player.positionStream,
      builder: (_, snap) {
        final pos = snap.data ?? Duration.zero;
        final progress = _drag ?? (pos.inMilliseconds / ms).clamp(0.0, 1.0);
        final shown = _drag != null ? Duration(milliseconds: (_drag! * ms).round()) : pos;
        return Column(children: [
          SeekBar(
            progress: progress,
            style: style,
            seed: widget.seed,
            animate: p.playing,
            onChanged: (v) => setState(() => _drag = v),
            onChangeEnd: (v) {
              p.player.seek(Duration(milliseconds: (v * ms).round()));
              setState(() => _drag = null);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(fmt(shown), style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
              Text(fmt(dur), style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]);
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerController>();
    final cs = Theme.of(context).colorScheme;
    final loopIcon = switch (p.loop) {
      LoopMode.off => Icons.repeat_rounded,
      LoopMode.all => Icons.repeat_on_rounded,
      LoopMode.one => Icons.repeat_one_on_rounded,
    };
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      IconButton(
        iconSize: 26,
        onPressed: p.toggleShuffle,
        icon: Icon(p.shuffleOn ? Icons.shuffle_on_rounded : Icons.shuffle_rounded,
            color: p.shuffleOn ? cs.primary : null),
      ),
      IconButton(iconSize: 42, onPressed: p.previous, icon: const Icon(Icons.skip_previous_rounded)),
      GestureDetector(
        onTap: p.toggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: BorderRadius.circular(p.playing ? 28 : 42), // круг ↔ скруглённый квадрат
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(p.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(p.playing), size: 46, color: cs.onPrimary),
          ),
        ),
      ),
      IconButton(iconSize: 42, onPressed: p.next, icon: const Icon(Icons.skip_next_rounded)),
      IconButton(
        iconSize: 26,
        onPressed: p.cycleLoop,
        icon: Icon(loopIcon, color: p.loop == LoopMode.off ? null : cs.primary),
      ),
    ]);
  }
}

class _QueueView extends StatelessWidget {
  const _QueueView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerController>();
    final cs = Theme.of(context).colorScheme;
    final items = p.orderedQueue;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final e = items[i];
        final cur = e.key == p.currentIndex;
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: cur ? cs.primary.withAlpha(36) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ListTile(
            onTap: () => p.jumpTo(e.key),
            leading: TrackArtwork(track: e.value, size: 48),
            title: Text(e.value.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: cur ? FontWeight.w700 : FontWeight.w500)),
            subtitle: Text(e.value.artistText(context), maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: cur ? Icon(Icons.equalizer_rounded, color: cs.primary) : Text(fmt(e.value.duration)),
          ),
        );
      },
    );
  }
}
