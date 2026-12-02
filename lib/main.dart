import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/crash_log.dart';
import 'state/library_controller.dart';
import 'state/player_controller.dart';
import 'state/playlists_controller.dart';
import 'state/settings_controller.dart';
import 'state/stats_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final prefs = await SharedPreferences.getInstance();
  CrashLog.init(prefs);

  // Уведомление с управлением, lock screen, Bluetooth-кнопки
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.xadyreal.fluxplayer.playback',
      androidNotificationChannelName: 'FluxPlayer',
      androidNotificationOngoing: true,
      androidNotificationIcon: 'drawable/ic_notification',
    );
    CrashLog.note('Фоновый сервис (уведомление) запущен');
  } catch (e, s) {
    CrashLog.add('JustAudioBackground.init: $e\n$s');
  }

  final settings = SettingsController(prefs);
  final library = LibraryController(prefs, settings);
  final playlists = PlaylistsController(prefs);
  final stats = StatsController(prefs);
  final player = PlayerController(prefs, settings, library, stats);

  // Трек дня: статистика узнаёт, какой трек играет в момент засчитывания прослушивания
  stats.currentTrackId = () => player.current?.id;

  // ---- «хлебные крошки» для поиска причины вылетов ----
  var lastLib = '';
  library.addListener(() {
    final s = 'Библиотека: треков=${library.tracks.length}, загрузка=${library.loading}, нет доступа=${library.permissionDenied}';
    if (s != lastLib) {
      lastLib = s;
      CrashLog.note(s);
    }
  });
  var lastPlayer = '';
  player.addListener(() {
    final s = 'Плеер: ${player.current?.title ?? '-'} | играет=${player.playing}';
    if (s != lastPlayer) {
      lastPlayer = s;
      CrashLog.note(s);
    }
  });
  player.player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) {
    CrashLog.add('Ошибка плеера: $e\n$st');
  });
  Permission.notification.status.then((s) => CrashLog.note('Разрешение на уведомления: $s'));

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: library),
      ChangeNotifierProvider.value(value: playlists),
      ChangeNotifierProvider.value(value: stats),
      ChangeNotifierProvider.value(value: player),
    ],
    child: const FluxApp(),
  ));
}
