import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Журнал ошибок и «хлебных крошек» запуска.
/// Если приложение в прошлый раз вылетело (в том числе нативно),
/// при следующем запуске покажется окно с журналом и кнопкой «Копировать».
class CrashLog {
  static SharedPreferences? _p;

  /// true, если прошлый сеанс оборвался, пока приложение было на экране.
  static bool previousCrashed = false;

  static void init(SharedPreferences p) {
    _p = p;
    previousCrashed = p.getBool('running') ?? false;
    p.setBool('running', true);
    WidgetsBinding.instance.addObserver(_Observer());
    note('──── запуск ────');

    FlutterError.onError = (d) {
      FlutterError.presentError(d);
      add('FlutterError: ${d.exceptionAsString()}\n${d.stack}');
    };
    PlatformDispatcher.instance.onError = (e, s) {
      add('Uncaught: $e\n$s');
      return true;
    };
  }

  static void note(String text) => add('• $text');

  static void add(String text) {
    final p = _p;
    if (p == null) return;
    final t = DateTime.now().toIso8601String().substring(11, 19);
    var all = '[$t] $text\n${p.getString('crash_log') ?? ''}';
    if (all.length > 20000) all = all.substring(0, 20000);
    p.setString('crash_log', all);
  }

  static String read() => _p?.getString('crash_log') ?? '';
  static void clear() => _p?.remove('crash_log');
}

class _Observer extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // «Нормальный» уход в фон сбрасывает флаг; вылет на экране — оставляет.
    CrashLog._p?.setBool('running', s == AppLifecycleState.resumed || s == AppLifecycleState.inactive);
  }
}
