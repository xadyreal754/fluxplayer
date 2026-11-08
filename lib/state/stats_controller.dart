import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Статистика. «Игровой день» начинается в 12:00 по местному времени.
class StatsController extends ChangeNotifier {
  StatsController(this._p) {
    final raw = _p.getString('stats');
    if (raw != null) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      totalPlays = j['plays'] ?? 0;
      totalSeconds = j['seconds'] ?? 0;
      (j['days'] as Map<String, dynamic>? ?? {}).forEach((k, v) => days[k] = List<int>.from(v));
    }
  }

  final SharedPreferences _p;
  int totalPlays = 0;
  int totalSeconds = 0;
  final Map<String, List<int>> days = {}; // key -> [plays, seconds]
  bool _dirty = false;

  static DateTime _logicalNow() => DateTime.now().subtract(const Duration(hours: 12));
  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<int> _today() => days.putIfAbsent(_key(_logicalNow()), () => [0, 0]);

  void addSeconds(int s) {
    totalSeconds += s;
    _today()[1] += s;
    _dirty = true;
  }

  void addPlay() {
    totalPlays++;
    _today()[0]++;
    _dirty = true;
    notifyListeners();
  }

  void flush() {
    if (!_dirty) return;
    _dirty = false;
    _p.setString('stats', jsonEncode({'plays': totalPlays, 'seconds': totalSeconds, 'days': days}));
  }

  int get minutes => totalSeconds ~/ 60;

  double get avgPerDay {
    if (days.isEmpty) return 0;
    final first = days.keys.reduce((a, b) => a.compareTo(b) < 0 ? a : b).split('-').map(int.parse).toList();
    final start = DateTime(first[0], first[1], first[2]);
    final now = _logicalNow();
    final n = DateTime(now.year, now.month, now.day).difference(start).inDays + 1;
    return totalPlays / (n < 1 ? 1 : n);
  }

  MapEntry<String, List<int>>? get bestDay {
    MapEntry<String, List<int>>? best;
    for (final e in days.entries) {
      if (best == null || e.value[1] > best.value[1]) best = e;
    }
    return (best == null || best.value[1] == 0) ? null : best;
  }

  int get streak {
    final now = _logicalNow();
    var d = DateTime(now.year, now.month, now.day);
    bool has(DateTime x) => (days[_key(x)]?[1] ?? 0) > 0;
    if (!has(d)) d = DateTime(d.year, d.month, d.day - 1); // период ещё не закончился
    var n = 0;
    while (has(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }
}
