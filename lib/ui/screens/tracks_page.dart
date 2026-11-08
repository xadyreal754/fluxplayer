import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../widgets/track_tile.dart';

class TracksPage extends StatefulWidget {
  const TracksPage({super.key});

  @override
  State<TracksPage> createState() => _TracksPageState();
}

class _TracksPageState extends State<TracksPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryController>();
    final player = context.read<PlayerController>();
    final cs = Theme.of(context).colorScheme;
    final q = _q.toLowerCase();
    final list = q.isEmpty
        ? lib.tracks
        : lib.tracks.where((t) => t.title.toLowerCase().contains(q) || t.artist.toLowerCase().contains(q)).toList();

    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SearchBar(
            hintText: context.tr('search_hint'),
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerHigh),
            leading: const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.search_rounded)),
            trailing: [
              if (_q.isNotEmpty)
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _q = '')),
            ],
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        Expanded(
          child: lib.permissionDenied
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(context.tr('need_permission')),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        await openAppSettings();
                        lib.load();
                      },
                      child: Text(context.tr('grant')),
                    ),
                  ]),
                )
              : lib.loading && lib.tracks.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: lib.load,
                      child: list.isEmpty
                          ? ListView(children: [
                              Padding(
                                padding: const EdgeInsets.all(48),
                                child: Center(child: Text(context.tr('no_tracks'))),
                              )
                            ])
                          : ListView.builder(
                              itemCount: list.length,
                              itemExtent: 64,
                              itemBuilder: (_, i) => TrackTile(
                                key: ValueKey(list[i].id),
                                track: list[i],
                                onTap: () => player.playTracks(list, index: i),
                              ),
                            ),
                    ),
        ),
      ]),
    );
  }
}
