import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Пропущенные дни, которые можно «закрыть» возобновлением.
class RestoreGap {
  RestoreGap(this.days, this.previousLength);
  final List<DateTime> days; // от новых к старым
  final int previousLength; // длина серии до обрыва
}

/// Статистика, серия, возобновления и трек дня.
/// «День» начинается в 12:00 по местному времени.
class StatsController extends ChangeNotifier {
  StatsController(this._p) {
    final raw = _p.getString('stats');
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    totalPlays = j['plays'] ?? 0;
    totalSeconds = j['seconds'] ?? 0;
    (j['days'] as Map<String, dynamic>? ?? {}).forEach((k, v) => days[k] = List<int>.from(v));
    (j['tp'] as Map<String, dynamic>? ?? {}).forEach((k, v) => trackPlays[k] = Map<String, int>.from(v));
    restored.addAll(List<String>.from(j['restored'] ?? const []));
    restoreMonths.addAll(List<String>.from(j['rm'] ?? const []));
  }

  static const monthlyRestores = 3;
  static const restoreWindowDays = 3; // восстановить можно недавний обрыв

  final SharedPreferences _p;
  int totalPlays = 0;
  int totalSeconds = 0;
  final Map<String, List<int>> days = {}; // день -> [треков, секунд]
  final Map<String, Map<String, int>> trackPlays = {}; // день -> {id трека: прослушиваний}
  final Set<String> restored = {}; // возобновлённые дни
  final List<String> restoreMonths = []; // 'yyyy-MM' на каждое потраченное возобновление
  int? Function()? currentTrackId; // задаётся в main.dart
  bool _dirty = false;

  // ---------- даты ----------
  static DateTime _logicalNow() => DateTime.now().subtract(const Duration(hours: 12));
  static DateTime _d(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _prev(DateTime d) => DateTime(d.year, d.month, d.day - 1);
  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
  static DateTime _parse(String k) {
    final p = k.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  static int _dayDiff(DateTime a, DateTime b) =>
      DateTime.utc(a.year, a.month, a.day).difference(DateTime.utc(b.year, b.month, b.day)).inDays;

  DateTime get today => _d(_logicalNow());

  // ---------- запись ----------
  List<int> _todayEntry() => days.putIfAbsent(_key(_logicalNow()), () => [0, 0]);

  void addSeconds(int s) {
    final t = _todayEntry();
    t[1] += s;
    totalSeconds += s;
    _dirty = true;
    // обновляем экран «Серия»: сразу в первую секунду дня и затем раз в 10 секунд
    if (t[1] == s || totalSeconds % 10 == 0) notifyListeners();
  }

  void addPlay() {
    totalPlays++;
    _todayEntry()[0]++;
    final id = currentTrackId?.call();
    if (id != null) {
      final m = trackPlays.putIfAbsent(_key(_logicalNow()), () => {});
      m['$id'] = (m['$id'] ?? 0) + 1;
    }
    _dirty = true;
    notifyListeners();
  }

  void flush() {
    if (!_dirty) return;
    _dirty = false;
    _p.setString(
      'stats',
      jsonEncode({
        'plays': totalPlays,
        'seconds': totalSeconds,
        'days': days,
        'tp': trackPlays,
        'restored': restored.toList(),
        'rm': restoreMonths,
      }),
    );
  }

  // ---------- чтение ----------
  int secondsOn(DateTime d) => days[_key(d)]?[1] ?? 0;
  int playsOn(DateTime d) => days[_key(d)]?[0] ?? 0;
  bool listened(DateTime d) => secondsOn(d) > 0;
  bool isRestored(DateTime d) => !listened(d) && restored.contains(_key(d));
  bool isActive(DateTime d) => listened(d) || restored.contains(_key(d));

  /// Самый прослушиваемый трек дня: (id трека, число прослушиваний).
  MapEntry<int, int>? topTrackOn(DateTime d) {
    final m = trackPlays[_key(d)];
    if (m == null || m.isEmpty) return null;
    MapEntry<String, int>? best;
    for (final e in m.entries) {
      if (best == null || e.value > best.value) best = e;
    }
    return MapEntry(int.parse(best!.key), best.value);
  }

  DateTime? get firstDay {
    DateTime? first;
    for (final k in [...days.entries.where((e) => e.value[1] > 0).map((e) => e.key), ...restored]) {
      final d = _parse(k);
      if (first == null || d.isBefore(first)) first = d;
    }
    return first;
  }

  int get minutes => totalSeconds ~/ 60;

  double get avgPerDay {
    final first = firstDay;
    if (first == null) return 0;
    final n = _dayDiff(today, first) + 1;
    return totalPlays / (n < 1 ? 1 : n);
  }

  MapEntry<String, List<int>>? get bestDay {
    MapEntry<String, List<int>>? best;
    for (final e in days.entries) {
      if (best == null || e.value[1] > best.value[1]) best = e;
    }
    return (best == null || best.value[1] == 0) ? null : best;
  }

  /// Текущая серия. Если сегодня музыки ещё не было, серия не теряется до конца дня.
  int get streak {
    var d = today;
    if (!isActive(d)) d = _prev(d);
    var n = 0;
    while (isActive(d)) {
      n++;
      d = _prev(d);
    }
    return n;
  }

  int get longestStreak {
    final keys = {...days.entries.where((e) => e.value[1] > 0).map((e) => e.key), ...restored}.toList()..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final k in keys) {
      final d = _parse(k);
      run = (prev != null && _dayDiff(d, prev) == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  // ---------- возобновление серии ----------
  int get restoresLeft {
    final used = restoreMonths.where((m) => m == _monthKey(DateTime.now())).length;
    return (monthlyRestores - used).clamp(0, monthlyRestores);
  }

  /// Последний обрыв, который ещё можно закрыть, либо null.
  RestoreGap? get gap {
    final first = firstDay;
    if (first == null) return null;
    var last = today;
    if (!isActive(last)) last = _prev(last);

    DateTime from; // с какого дня идём назад искать пропуски
    if (isActive(last)) {
      var s = last;
      while (isActive(_prev(s))) {
        s = _prev(s);
      }
      from = s; // начало текущей серии
    } else {
      from = today; // серии сейчас нет
    }

    final missed = <DateTime>[];
    var x = _prev(from);
    while (x.isAfter(first) && !isActive(x)) {
      missed.add(x);
      x = _prev(x);
    }
    if (missed.isEmpty || !isActive(x)) return null;
    if (_dayDiff(today, missed.first) > restoreWindowDays) return null;

    var len = 0;
    var y = x;
    while (isActive(y)) {
      len++;
      y = _prev(y);
    }
    return RestoreGap(missed, len);
  }

  bool restore() {
    final g = gap;
    if (g == null || g.days.length > restoresLeft) return false;
    final m = _monthKey(DateTime.now());
    for (final d in g.days) {
      restored.add(_key(d));
      restoreMonths.add(m);
    }
    _dirty = true;
    flush();
    notifyListeners();
    return true;
  }
}
