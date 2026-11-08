import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'state/library_controller.dart';
import 'state/player_controller.dart';
import 'state/playlists_controller.dart';
import 'state/settings_controller.dart';
import 'state/stats_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Уведомление с управлением, lock screen, Bluetooth-кнопки
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.xadyreal.fluxplayer.playback',
    androidNotificationChannelName: 'FluxPlayer',
    androidNotificationOngoing: true,
    androidNotificationIcon: 'drawable/ic_notification',
  );

  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(prefs);
  final library = LibraryController(prefs, settings);
  final playlists = PlaylistsController(prefs);
  final stats = StatsController(prefs);
  final player = PlayerController(prefs, settings, library, stats);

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
