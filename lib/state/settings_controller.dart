import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SliderStyle { normal, thin, smooth, wave, squiggly }

enum CoverShape { circle, rounded }

enum InterruptionMode { none, pause, duck }

class SettingsController extends ChangeNotifier {
  SettingsController(this._p) {
    darkMode = _p.getBool('darkMode') ?? true;
    amoled = _p.getBool('amoled') ?? false;
    dynamicColor = _p.getBool('dynamicColor') ?? false;
    coverAccent = _p.getBool('coverAccent') ?? true;
    showNext = _p.getBool('showNext') ?? false;
    crossfade = _p.getBool('crossfade') ?? false;
    resumeLast = _p.getBool('resumeLast') ?? false;
    playlistGrid = _p.getBool('playlistGrid') ?? true;
    sliderStyle = _en(SliderStyle.values, 'sliderStyle', SliderStyle.squiggly);
    playerCover = _en(CoverShape.values, 'playerCover', CoverShape.rounded);
    miniCover = _en(CoverShape.values, 'miniCover', CoverShape.rounded);
    interruption = _en(InterruptionMode.values, 'interruption', InterruptionMode.none);
    final sys = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    language = _p.getString('language') ?? (sys == 'ru' ? 'ru' : 'en');
    musicFolder = _p.getString('musicFolder');
  }

  final SharedPreferences _p;
  late bool darkMode, amoled, dynamicColor, coverAccent, showNext, crossfade, resumeLast, playlistGrid;
  late SliderStyle sliderStyle;
  late CoverShape playerCover, miniCover;
  late InterruptionMode interruption;
  late String language;
  String? musicFolder;

  T _en<T extends Enum>(List<T> v, String k, T d) {
    final i = _p.getInt(k);
    return (i != null && i >= 0 && i < v.length) ? v[i] : d;
  }

  void _b(String k, bool v) {
    _p.setBool(k, v);
    notifyListeners();
  }

  void _e(String k, Enum v) {
    _p.setInt(k, v.index);
    notifyListeners();
  }

  /// 0 — светлая, 1 — тёмная, 2 — AMOLED
  int get themeIndex => !darkMode ? 0 : (amoled ? 2 : 1);

  void setThemeIndex(int i) {
    darkMode = i >= 1;
    amoled = i == 2;
    _p.setBool('darkMode', darkMode);
    _p.setBool('amoled', amoled);
    notifyListeners();
  }

  void setDynamic(bool v) { dynamicColor = v; _b('dynamicColor', v); }
  void setCoverAccent(bool v) { coverAccent = v; _b('coverAccent', v); }
  void setShowNext(bool v) { showNext = v; _b('showNext', v); }
  void setCrossfade(bool v) { crossfade = v; _b('crossfade', v); }
  void setResumeLast(bool v) { resumeLast = v; _b('resumeLast', v); }
  void setPlaylistGrid(bool v) { playlistGrid = v; _b('playlistGrid', v); }
  void setSlider(SliderStyle v) { sliderStyle = v; _e('sliderStyle', v); }
  void setPlayerCover(CoverShape v) { playerCover = v; _e('playerCover', v); }
  void setMiniCover(CoverShape v) { miniCover = v; _e('miniCover', v); }
  void setInterruption(InterruptionMode v) { interruption = v; _e('interruption', v); }

  void setLanguage(String v) {
    language = v;
    _p.setString('language', v);
    notifyListeners();
  }

  void setFolder(String? v) {
    musicFolder = v;
    v == null ? _p.remove('musicFolder') : _p.setString('musicFolder', v);
    notifyListeners();
  }
}
