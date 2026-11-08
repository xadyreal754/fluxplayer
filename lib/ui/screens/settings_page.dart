import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../state/library_controller.dart';
import '../../state/settings_controller.dart';
import '../../state/stats_controller.dart';
import '../widgets/seek_bar.dart';

String sliderName(BuildContext c, SliderStyle s) => c.tr('slider_${s.name}');

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final lib = context.read<LibraryController>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        _Section(title: context.tr('appearance'), children: [
          _Seg<bool>(
            value: s.darkMode,
            onChanged: s.setDark,
            options: [
              (false, context.tr('theme_light'), Icons.light_mode_rounded),
              (true, context.tr('theme_dark'), Icons.dark_mode_rounded),
            ],
          ),
          SwitchListTile(
            title: Text(context.tr('dynamic_color')),
            subtitle: Text(context.tr('dynamic_color_sub')),
            value: s.dynamicColor,
            onChanged: s.setDynamic,
          ),
        ]),
        _Section(title: context.tr('player'), children: [
          ListTile(
            title: Text(context.tr('slider')),
            subtitle: Text(sliderName(context, s.sliderStyle)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SliderStylePage())),
          ),
          SwitchListTile(
            title: Text(context.tr('cover_accent')),
            subtitle: Text(context.tr('cover_accent_sub')),
            value: s.coverAccent,
            onChanged: s.setCoverAccent,
          ),
          _Label(context.tr('cover_shape')),
          _Seg<CoverShape>(
            value: s.playerCover,
            onChanged: s.setPlayerCover,
            options: [
              (CoverShape.circle, context.tr('shape_circle'), Icons.circle_outlined),
              (CoverShape.rounded, context.tr('shape_square'), Icons.rounded_corner_rounded),
            ],
          ),
          SwitchListTile(
            title: Text(context.tr('show_next')),
            subtitle: Text(context.tr('show_next_sub')),
            value: s.showNext,
            onChanged: s.setShowNext,
          ),
        ]),
        _Section(title: context.tr('mini_player'), children: [
          _Label(context.tr('cover_shape')),
          _Seg<CoverShape>(
            value: s.miniCover,
            onChanged: s.setMiniCover,
            options: [
              (CoverShape.circle, context.tr('shape_circle'), Icons.circle_outlined),
              (CoverShape.rounded, context.tr('shape_square'), Icons.rounded_corner_rounded),
            ],
          ),
        ]),
        _Section(title: context.tr('audio'), children: [
          SwitchListTile(
            title: Text(context.tr('crossfade')),
            subtitle: Text(context.tr('crossfade_sub')),
            value: s.crossfade,
            onChanged: s.setCrossfade,
          ),
          _Label(context.tr('on_notification')),
          _Seg<InterruptionMode>(
            value: s.interruption,
            onChanged: s.setInterruption,
            options: [
              (InterruptionMode.none, context.tr('int_none'), Icons.block_rounded),
              (InterruptionMode.pause, context.tr('int_pause'), Icons.pause_rounded),
              (InterruptionMode.duck, context.tr('int_duck'), Icons.volume_down_rounded),
            ],
            compact: true,
          ),
        ]),
        _Section(title: context.tr('general'), children: [
          ListTile(
            leading: const Icon(Icons.folder_rounded),
            title: Text(context.tr('music_folder')),
            subtitle: Text(s.musicFolder ?? context.tr('folder_all'), maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: s.musicFolder == null
                ? null
                : IconButton(
                    tooltip: context.tr('folder_reset'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      s.setFolder(null);
                      lib.load();
                    },
                  ),
            onTap: () async {
              final dir = await FilePicker.platform.getDirectoryPath();
              if (dir != null) {
                s.setFolder(dir);
                lib.load();
              }
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.history_rounded),
            title: Text(context.tr('resume_last')),
            subtitle: Text(context.tr('resume_last_sub')),
            value: s.resumeLast,
            onChanged: s.setResumeLast,
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart_rounded),
            title: Text(context.tr('stats')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StatsPage())),
          ),
        ]),
        _Section(title: context.tr('language'), children: [
          _Seg<String>(
            value: s.language,
            onChanged: s.setLanguage, // применяется мгновенно, без перезапуска
            options: const [('ru', 'Русский', Icons.language_rounded), ('en', 'English', Icons.language_rounded)],
          ),
        ]),
        _Section(title: context.tr('about'), children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: cs.primaryContainer,
              child: Icon(Icons.graphic_eq_rounded, color: cs.onPrimaryContainer),
            ),
            title: const Text('FluxPlayer', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${context.tr('version')}: 1.0\n${context.tr('made_by', {'name': 'xadyreal754'})}'),
            isThreeLine: true,
          ),
        ]),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 0, 8),
          child: Text(title, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 14)),
        ),
        Material(
          color: cs.surfaceContainer,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(text, style: const TextStyle(fontSize: 16)),
        ),
      );
}

class _Seg<T> extends StatelessWidget {
  const _Seg({required this.value, required this.onChanged, required this.options, this.compact = false});
  final T value;
  final ValueChanged<T> onChanged;
  final List<(T, String, IconData)> options;
  final bool compact;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [
              for (final o in options)
                ButtonSegment(
                  value: o.$1,
                  icon: compact ? null : Icon(o.$3, size: 18),
                  label: Text(o.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                ),
            ],
            selected: {value},
            onSelectionChanged: (v) => onChanged(v.first),
          ),
        ),
      );
}

// ---------- виды слайдера (как на скриншоте) ----------

class SliderStylePage extends StatelessWidget {
  const SliderStylePage({super.key});

  static const _icons = {
    SliderStyle.normal: Icons.radio_button_unchecked_rounded,
    SliderStyle.thin: Icons.horizontal_rule_rounded,
    SliderStyle.smooth: Icons.toggle_off_outlined,
    SliderStyle.wave: Icons.graphic_eq_rounded,
    SliderStyle.squiggly: Icons.waves_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('slider'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        for (final st in SliderStyle.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => s.setSlider(st),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                decoration: BoxDecoration(
                  color: s.sliderStyle == st ? cs.primaryContainer : cs.surfaceContainer,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(children: [
                  Row(children: [
                    Icon(_icons[st], color: s.sliderStyle == st ? cs.onPrimaryContainer : cs.onSurfaceVariant),
                    const SizedBox(width: 14),
                    Expanded(child: Text(sliderName(context, st), style: const TextStyle(fontSize: 18))),
                    if (s.sliderStyle == st) Icon(Icons.check_rounded, color: cs.primary),
                  ]),
                  const SizedBox(height: 8),
                  IgnorePointer(
                    child: SeekBar(progress: 0.45, style: st, seed: 7, animate: s.sliderStyle == st),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

// ---------- статистика ----------

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<StatsController>();
    final cs = Theme.of(context).colorScheme;
    final best = st.bestDay;
    String bestText = context.tr('no_data');
    if (best != null) {
      final d = best.key.split('-');
      bestText = context.tr('stat_best_val', {'date': '${d[2]}.${d[1]}.${d[0]}', 'min': best.value[1] ~/ 60});
    }

    Widget card(IconData icon, String label, String value, {String? sub, bool big = false}) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: big ? cs.primaryContainer : cs.surfaceContainer,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(children: [
            Icon(icon, size: 30, color: big ? cs.onPrimaryContainer : cs.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(color: big ? cs.onPrimaryContainer : cs.onSurfaceVariant)),
                Text(value, style: TextStyle(fontSize: big ? 40 : 24, fontWeight: FontWeight.w800,
                    color: big ? cs.onPrimaryContainer : null)),
                if (sub != null) Text(sub, style: TextStyle(color: big ? cs.onPrimaryContainer : cs.onSurfaceVariant)),
              ]),
            ),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('stats'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        card(Icons.local_fire_department_rounded, context.tr('stat_streak'), '${st.streak}',
            sub: context.tr('stat_streak_sub'), big: true),
        const SizedBox(height: 10),
        card(Icons.music_note_rounded, context.tr('stat_tracks'), '${st.totalPlays}'),
        const SizedBox(height: 10),
        card(Icons.timer_rounded, context.tr('stat_minutes'), '${st.minutes}'),
        const SizedBox(height: 10),
        card(Icons.calendar_view_day_rounded, context.tr('stat_avg'), st.avgPerDay.toStringAsFixed(1)),
        const SizedBox(height: 10),
        card(Icons.emoji_events_rounded, context.tr('stat_best'), bestText),
      ]),
    );
  }
}
