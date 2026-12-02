import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../core/l10n_extra.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../widgets/mini_player.dart';
import 'playlists_page.dart';
import 'settings_page.dart';
import 'streak_page.dart';
import 'tracks_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lib = context.read<LibraryController>();
      final player = context.read<PlayerController>();
      await lib.load();
      await player.checkResume();
      if (!mounted || player.pendingResume == null) return;
      final r = player.pendingResume!;
      final track = r.tracks[r.index];
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.tr('resume_title')),
          content: Text(ctx.tr('resume_body', {'title': track.title, 'time': fmt(r.position)})),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('no'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('continue'))),
          ],
        ),
      );
      ok == true ? player.resume() : player.dismissResume();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [TracksPage(), PlaylistsPage(), StreakPage(), SettingsPage()],
      ),
      bottomNavigationBar: Material(
        color: cs.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              NavigationDestination(
                  icon: const Icon(Icons.music_note_outlined),
                  selectedIcon: const Icon(Icons.music_note_rounded),
                  label: context.tr('tracks')),
              NavigationDestination(
                  icon: const Icon(Icons.queue_music_outlined),
                  selectedIcon: const Icon(Icons.queue_music_rounded),
                  label: context.tr('playlists')),
              NavigationDestination(
                  icon: const Icon(Icons.local_fire_department_outlined),
                  selectedIcon: const Icon(Icons.local_fire_department_rounded),
                  label: context.x('tab_streak')),
              NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings_rounded),
                  label: context.tr('settings')),
            ],
          ),
        ]),
      ),
    );
  }
}
