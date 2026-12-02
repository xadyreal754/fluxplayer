import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../core/l10n_extra.dart';
import '../../state/library_controller.dart';
import '../../state/stats_controller.dart';
import '../widgets/artwork.dart';

DateTime _prev(DateTime d) => DateTime(d.year, d.month, d.day - 1);
DateTime _next(DateTime d) => DateTime(d.year, d.month, d.day + 1);
bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

enum _Status { active, restored, missed, pending, none, future }

_Status _statusOf(StatsController st, DateTime d) {
  final today = st.today;
  if (d.isAfter(today)) return _Status.future;
  if (st.listened(d)) return _Status.active;
  if (st.isRestored(d)) return _Status.restored;
  if (_same(d, today)) return _Status.pending;
  final first = st.firstDay;
  if (first != null && d.isAfter(first)) return _Status.missed;
  return _Status.none;
}

class StreakPage extends StatefulWidget {
  const StreakPage({super.key});

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final t = context.read<StatsController>().today;
    _month = DateTime(t.year, t.month);
    _selected = t;
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<StatsController>();
    final lib = context.watch<LibraryController>();
    final cs = Theme.of(context).colorScheme;
    final gap = st.gap;

    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        _Header(streak: st.streak),
        const SizedBox(height: 20),
        if (gap != null) ...[_RestoreCard(gap: gap, st: st), const SizedBox(height: 16)],
        _calendar(st, cs),
        const SizedBox(height: 16),
        _detail(st, lib, cs),
        const SizedBox(height: 16),
        _totals(st, cs),
      ]),
    );
  }

  // ---------- календарь ----------
  Widget _calendar(StatsController st, ColorScheme cs) {
    final now = st.today;
    final canNext = _month.isBefore(DateTime(now.year, now.month));
    final lead = DateTime(_month.year, _month.month, 1).weekday - 1;
    final dim = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((lead + dim) / 7).ceil();

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(color: cs.surfaceContainer, borderRadius: BorderRadius.circular(28)),
      child: Column(children: [
        Row(children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
          ),
          Expanded(
            child: Center(
              child: Text('${context.monthName(_month.month)} ${_month.year}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: canNext ? () => setState(() => _month = DateTime(_month.year, _month.month + 1)) : null,
          ),
        ]),
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Center(
                child: Text(context.weekdayShort(i),
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(children: [
            for (var c = 0; c < 7; c++)
              Expanded(child: _cellAt(r * 7 + c - lead + 1, c, dim, st, cs)),
          ]),
      ]),
    );
  }

  Widget _cellAt(int dayNum, int col, int dim, StatsController st, ColorScheme cs) {
    if (dayNum < 1 || dayNum > dim) return const AspectRatio(aspectRatio: 1, child: SizedBox());
    final d = DateTime(_month.year, _month.month, dayNum);
    final status = _statusOf(st, d);
    final active = status == _Status.active || status == _Status.restored;
    final prevActive = col > 0 && st.isActive(_prev(d));
    final nextActive = col < 6 && st.isActive(_next(d));
    final selected = _same(d, _selected);
    final isToday = _same(d, st.today);

    final Color circle = status == _Status.active
        ? cs.primary
        : status == _Status.restored
            ? cs.tertiary
            : Colors.transparent;
    final Color textColor = status == _Status.active
        ? cs.onPrimary
        : status == _Status.restored
            ? cs.onTertiary
            : status == _Status.future
                ? cs.onSurface.withAlpha(70)
                : cs.onSurface;
    final band = status == _Status.restored ? cs.tertiaryContainer : cs.primaryContainer;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: status == _Status.future ? null : () => setState(() => _selected = d),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(alignment: Alignment.center, children: [
          // полоска, соединяющая дни серии
          if (active)
            FractionallySizedBox(
              heightFactor: 0.7,
              child: Row(children: [
                Expanded(child: ColoredBox(color: prevActive ? band : Colors.transparent)),
                Expanded(child: ColoredBox(color: nextActive ? band : Colors.transparent)),
              ]),
            ),
          FractionallySizedBox(
            widthFactor: 0.78,
            heightFactor: 0.78,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: circle,
                border: selected
                    ? Border.all(color: cs.onSurface, width: 2)
                    : (isToday && !active ? Border.all(color: cs.primary, width: 1.5) : null),
              ),
              child: Center(
                child: Text('${d.day}',
                    style: TextStyle(color: textColor, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
              ),
            ),
          ),
          // точка под числом: серия оборвалась
          if (status == _Status.missed)
            Positioned(
              bottom: 3,
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(color: cs.error, shape: BoxShape.circle),
              ),
            ),
        ]),
      ),
    );
  }

  // ---------- выбранный день ----------
  Widget _detail(StatsController st, LibraryController lib, ColorScheme cs) {
    final d = _selected;
    final status = _statusOf(st, d);
    final secs = st.secondsOn(d);
    final top = st.topTrackOn(d);
    final track = top == null ? null : lib.byId(top.key);

    final (IconData icon, Color color, String label) = switch (status) {
      _Status.active => (Icons.local_fire_department_rounded, cs.primary, context.x('state_listened')),
      _Status.restored => (Icons.history_rounded, cs.tertiary, context.x('state_restored')),
      _Status.missed => (Icons.heart_broken_rounded, cs.error, context.x('state_missed')),
      _Status.pending => (Icons.hourglass_empty_rounded, cs.onSurfaceVariant, context.x('state_today')),
      _ => (Icons.remove_rounded, cs.onSurfaceVariant, context.x('state_none')),
    };

    final minutes = secs == 0 ? '0' : (secs < 60 ? '<1' : '${secs ~/ 60}');

    Widget big(String value, String caption) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.1)),
            Text(caption, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
          ]),
        );

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: cs.surfaceContainer, borderRadius: BorderRadius.circular(28)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.dateLabel(d), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text(label, style: TextStyle(color: cs.onSurfaceVariant)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            big(minutes, context.x('minutes_label')),
            big('${st.playsOn(d)}', context.x('plays_label')),
          ]),
          if (top != null && track != null) ...[
            const SizedBox(height: 18),
            Text(context.x('track_of_day'),
                style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Row(children: [
              TrackArtwork(track: track, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(track.artistText(context), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: cs.onSurfaceVariant)),
                ]),
              ),
              Text(context.playsTimes(top.value), style: TextStyle(color: cs.onSurfaceVariant)),
            ]),
          ],
        ]),
      ),
    );
  }

  // ---------- общая статистика ----------
  Widget _totals(StatsController st, ColorScheme cs) {
    final best = st.bestDay;
    var bestText = context.tr('no_data');
    if (best != null) {
      final p = best.key.split('-').map(int.parse).toList();
      bestText = '${context.dateLabel(DateTime(p[0], p[1], p[2]))} · ${best.value[1] ~/ 60}';
    }
    Widget card(IconData icon, String label, String value) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: cs.surfaceContainer, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 22, color: cs.primary),
            const SizedBox(height: 8),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(label, maxLines: 2, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
          ]),
        );
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.6,
      children: [
        card(Icons.music_note_rounded, context.tr('stat_tracks'), '${st.totalPlays}'),
        card(Icons.timer_rounded, context.tr('stat_minutes'), '${st.minutes}'),
        card(Icons.calendar_view_day_rounded, context.tr('stat_avg'), st.avgPerDay.toStringAsFixed(1)),
        card(Icons.emoji_events_rounded, context.x('stat_longest'), '${st.longestStreak} ${context.x('days_short')}'),
        card(Icons.star_rounded, context.tr('stat_best'), bestText),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(children: [
      const SizedBox(height: 8),
      TweenAnimationBuilder<double>(
        key: ValueKey(streak),
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: Icon(Icons.local_fire_department_rounded,
            size: 64, color: streak > 0 ? cs.tertiary : cs.onSurfaceVariant.withAlpha(120)),
      ),
      Text('$streak', style: const TextStyle(fontSize: 84, fontWeight: FontWeight.w800, height: 1.05)),
      Text(context.streakLabel(streak), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 16)),
    ]);
  }
}

class _RestoreCard extends StatelessWidget {
  const _RestoreCard({required this.gap, required this.st});
  final RestoreGap gap;
  final StatsController st;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final left = st.restoresLeft;
    final need = gap.days.length;
    final can = need <= left;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.history_rounded, color: cs.onTertiaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.x('restore_title'),
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: cs.onTertiaryContainer)),
              Text(context.x('restore_prev', {'n': gap.previousLength}),
                  style: TextStyle(color: cs.onTertiaryContainer)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Text(
          can
              ? context.x('restore_left', {'left': left, 'total': StatsController.monthlyRestores})
              : context.x('restore_need', {'g': need, 'left': left}),
          style: TextStyle(color: cs.onTertiaryContainer, fontSize: 13),
        ),
        if (can && need > 1)
          Text(context.x('restore_cost', {'g': need}), style: TextStyle(color: cs.onTertiaryContainer, fontSize: 13)),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: can
                ? () {
                    if (st.restore()) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.x('restore_done'))));
                    }
                  }
                : null,
            child: Text(context.x('restore_btn')),
          ),
        ),
      ]),
    );
  }
}
