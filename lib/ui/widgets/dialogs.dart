import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models/track.dart';
import '../../state/library_controller.dart';
import '../../state/player_controller.dart';
import '../../state/playlists_controller.dart';
import 'artwork.dart';

// ---------- плейлисты ----------

/// Диалог создания (или переименования, если [initial] задан). Возвращает введённое имя.
Future<String?> showNameDialog(BuildContext context, {String? initial}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr(initial == null ? 'new_playlist' : 'rename')),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: ctx.tr('playlist_name')),
        onSubmitted: (v) {
          if (v.trim().isNotEmpty) Navigator.pop(ctx, v);
        },
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('cancel'))),
        FilledButton(
          onPressed: () {
            if (ctrl.text.trim().isNotEmpty) Navigator.pop(ctx, ctrl.text);
          },
          child: Text(ctx.tr(initial == null ? 'create' : 'save')),
        ),
      ],
    ),
  );
}

Future<bool> showConfirm(BuildContext context, String message, String confirmLabel) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return r ?? false;
}

Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  final pls = context.read<PlaylistsController>();
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Consumer<PlaylistsController>(
        builder: (ctx, c, _) => ListView(shrinkWrap: true, children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.add_rounded)),
            title: Text(ctx.tr('new_playlist')),
            onTap: () async {
              final name = await showNameDialog(ctx);
              if (name == null) return;
              final p = pls.create(name);
              pls.addTracks(p.id, [track.id]);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
          for (final p in c.items)
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.queue_music_rounded)),
              title: Text(p.displayName(ctx)),
              subtitle: Text(ctx.tracksCount(p.trackIds.length)),
              trailing: p.trackIds.contains(track.id) ? const Icon(Icons.check_rounded) : null,
              onTap: () {
                pls.addTracks(p.id, [track.id]);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(ctx.tr('added', {'name': p.displayName(ctx)}))));
              },
            ),
        ]),
      ),
    ),
  );
}

/// Выбор нескольких треков для добавления в плейлист.
Future<void> showPickTracksSheet(BuildContext context, {required Set<int> exclude, required ValueChanged<List<int>> onDone}) {
  final all = context.read<LibraryController>().tracks.where((t) => !exclude.contains(t.id)).toList();
  final selected = <int>{};
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (ctx, scroll) => StatefulBuilder(
        builder: (ctx, setState) => Column(children: [
          Expanded(
            child: ListView.builder(
              controller: scroll,
              itemCount: all.length,
              itemBuilder: (_, i) {
                final t = all[i];
                return CheckboxListTile(
                  value: selected.contains(t.id),
                  onChanged: (v) => setState(() => v! ? selected.add(t.id) : selected.remove(t.id)),
                  secondary: TrackArtwork(track: t, size: 48),
                  title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(t.artistText(ctx), maxLines: 1, overflow: TextOverflow.ellipsis),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: selected.isEmpty
                      ? null
                      : () {
                          onDone(selected.toList());
                          Navigator.pop(ctx);
                        },
                  child: Text(ctx.tr('add_n', {'n': selected.length})),
                ),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

// ---------- редактирование трека ----------

Future<void> showEditTrackDialog(BuildContext context, Track track) {
  final title = TextEditingController(text: track.title);
  final artist = TextEditingController(text: track.artist);
  String? cover = track.customCover;
  final lib = context.read<LibraryController>();
  return showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(ctx.tr('edit_track')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            GestureDetector(
              onTap: () async {
                final x = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (x != null) setState(() => cover = x.path);
              },
              child: Stack(alignment: Alignment.bottomRight, children: [
                TrackArtwork(track: track.copyWith(customCover: cover), size: 120),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Theme.of(ctx).colorScheme.primary,
                  child: Icon(Icons.edit_rounded, size: 18, color: Theme.of(ctx).colorScheme.onPrimary),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            TextField(controller: title, decoration: InputDecoration(labelText: ctx.tr('field_title'))),
            const SizedBox(height: 12),
            TextField(controller: artist, decoration: InputDecoration(labelText: ctx.tr('field_artist'))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('cancel'))),
          FilledButton(
            onPressed: () async {
              await lib.saveEdit(track,
                  title: title.text.trim().isEmpty ? track.title : title.text.trim(),
                  artist: artist.text.trim(),
                  coverSource: cover);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('save')),
          ),
        ],
      ),
    ),
  );
}

// ---------- таймер сна ----------

Future<void> showSleepTimerDialog(BuildContext context) {
  final player = context.read<PlayerController>();
  final ctrl = TextEditingController(text: '30:00');
  String? error;
  return showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(ctx.tr('sleep_timer')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.tr('sleep_hint')),
          ValueListenableBuilder<Duration?>(
            valueListenable: player.sleepRemaining,
            builder: (_, d, __) => d == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(ctx.tr('sleep_left', {'time': fmt(d)}),
                        style: TextStyle(color: Theme.of(ctx).colorScheme.primary, fontWeight: FontWeight.w600)),
                  ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.datetime,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9:]'))],
            decoration: InputDecoration(hintText: 'мм:сс', errorText: error),
          ),
        ]),
        actions: [
          if (player.sleepRemaining.value != null)
            TextButton(
              onPressed: () {
                player.cancelSleep();
                Navigator.pop(ctx);
              },
              child: Text(ctx.tr('disable')),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('cancel'))),
          FilledButton(
            onPressed: () {
              final m = RegExp(r'^(\d{1,3}):([0-5]?\d)$').firstMatch(ctrl.text.trim());
              final plain = int.tryParse(ctrl.text.trim());
              Duration? d;
              if (m != null) {
                d = Duration(minutes: int.parse(m.group(1)!), seconds: int.parse(m.group(2)!));
              } else if (plain != null) {
                d = Duration(minutes: plain);
              }
              if (d == null || d == Duration.zero) {
                setState(() => error = ctx.tr('sleep_invalid'));
                return;
              }
              player.startSleep(d);
              Navigator.pop(ctx);
            },
            child: Text(ctx.tr('enable')),
          ),
        ],
      ),
    ),
  );
}

// ---------- скорость ----------

Future<void> showSpeedSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Consumer<PlayerController>(
        builder: (ctx, p, _) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ctx.tr('speed'), style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('${p.speed.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')}x',
                style: Theme.of(ctx).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
            Slider(value: p.speed.clamp(0.5, 2.0), min: 0.5, max: 2.0, divisions: 15, onChanged: p.setSpeed),
            Wrap(spacing: 8, children: [
              for (final v in [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
                ChoiceChip(label: Text('${v}x'), selected: (p.speed - v).abs() < 0.01, onSelected: (_) => p.setSpeed(v)),
            ]),
          ]),
        ),
      ),
    ),
  );
}

// ---------- эквалайзер ----------

Future<void> showEqualizerSheet(BuildContext context) {
  final eq = context.read<PlayerController>().equalizer;
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
            StreamBuilder<bool>(
              stream: eq.enabledStream,
              initialData: false,
              builder: (_, s) => SwitchListTile(
                title: Text(ctx.tr('eq_on')),
                value: s.data ?? false,
                onChanged: eq.setEnabled,
              ),
            ),
            FutureBuilder<AndroidEqualizerParameters>(
              future: eq.parameters,
              builder: (_, snap) {
                final params = snap.data;
                if (params == null) return const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator());
                return SizedBox(
                  height: 240,
                  child: Row(children: [
                    for (final band in params.bands)
                      Expanded(
                        child: Column(children: [
                          Expanded(
                            child: StreamBuilder<double>(
                              stream: band.gainStream,
                              initialData: band.gain,
                              builder: (_, g) => RotatedBox(
                                quarterTurns: 3,
                                child: Slider(
                                  min: params.minDecibels,
                                  max: params.maxDecibels,
                                  value: (g.data ?? band.gain).clamp(params.minDecibels, params.maxDecibels),
                                  onChanged: band.setGain,
                                ),
                              ),
                            ),
                          ),
                          Text(_hz(band.centerFrequency), style: const TextStyle(fontSize: 12)),
                        ]),
                      ),
                  ]),
                );
              },
            ),
        ]),
      ),
    ),
  );
}

String _hz(double f) => f >= 1000 ? '${(f / 1000).toStringAsFixed(f % 1000 == 0 ? 0 : 1)}k' : '${f.round()}';
