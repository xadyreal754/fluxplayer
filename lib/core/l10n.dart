import 'package:flutter/widgets.dart';
import '../data/models/track.dart';
import '../data/models/playlist.dart';

// [ru, en]
const _s = <String, List<String>>{
  'tracks': ['Треки', 'Tracks'],
  'playlists': ['Плейлисты', 'Playlists'],
  'settings': ['Настройки', 'Settings'],
  'search_hint': ['Поиск трека', 'Search tracks'],
  'no_tracks': ['Треки не найдены', 'No tracks found'],
  'need_permission': ['Для работы нужен доступ к музыке на устройстве', 'Access to music on the device is required'],
  'grant': ['Разрешить', 'Grant access'],
  'unknown_artist': ['Неизвестный артист', 'Unknown artist'],
  'playlists_empty': ['У вас нет плейлистов. Чтобы создать плейлист, нажмите +', 'You have no playlists. Tap + to create one'],
  'new_playlist': ['Новый плейлист', 'New playlist'],
  'playlist_name': ['Название плейлиста', 'Playlist name'],
  'create': ['Создать', 'Create'],
  'cancel': ['Отмена', 'Cancel'],
  'delete': ['Удалить', 'Delete'],
  'delete_playlist': ['Удалить плейлист', 'Delete playlist'],
  'delete_playlist_q': ['Удалить плейлист «{name}»?', 'Delete playlist “{name}”?'],
  'rename': ['Изменить название', 'Rename'],
  'reorder': ['Изменить порядок треков', 'Reorder tracks'],
  'add_track': ['Добавить трек', 'Add tracks'],
  'add_n': ['Добавить ({n})', 'Add ({n})'],
  'play': ['Прослушать', 'Play'],
  'done': ['Готово', 'Done'],
  'save': ['Сохранить', 'Save'],
  'empty_playlist': ['В плейлисте пока нет треков', 'This playlist is empty'],
  'remove_from_playlist': ['Убрать из плейлиста', 'Remove from playlist'],
  'add_to_playlist': ['Добавить в плейлист', 'Add to playlist'],
  'added': ['Добавлено в «{name}»', 'Added to “{name}”'],
  'queue': ['Очередь', 'Queue'],
  'favorites': ['Избранное', 'Favorites'],
  'speed': ['Скорость', 'Speed'],
  'equalizer': ['Эквалайзер', 'Equalizer'],
  'eq_on': ['Включить эквалайзер', 'Enable equalizer'],
  'go_artist': ['Перейти к артисту', 'Go to artist'],
  'sleep_timer': ['Таймер сна', 'Sleep timer'],
  'sleep_hint': ['Музыка остановится по истечении времени (мм:сс)', 'Playback stops when time runs out (mm:ss)'],
  'sleep_left': ['Осталось {time}', '{time} left'],
  'sleep_invalid': ['Введите время в формате мм:сс', 'Enter time as mm:ss'],
  'enable': ['Включить', 'Start'],
  'disable': ['Выключить', 'Turn off'],
  'edit': ['Редактировать', 'Edit'],
  'edit_track': ['Редактировать трек', 'Edit track'],
  'field_title': ['Название', 'Title'],
  'field_artist': ['Исполнитель', 'Artist'],
  'change_cover': ['Сменить обложку', 'Change cover'],
  'next_up': ['Далее: {title}', 'Next: {title}'],
  'appearance': ['Тема', 'Theme'],
  'theme_light': ['Светлая', 'Light'],
  'theme_dark': ['Тёмная', 'Dark'],
  'dynamic_color': ['Акцентный цвет системы', 'System accent color'],
  'dynamic_color_sub': ['Тема подстраивается под цвет Android', 'Theme follows Android accent color'],
  'player': ['Плеер', 'Player'],
  'slider': ['Слайдер', 'Slider'],
  'slider_normal': ['Обычный', 'Normal'],
  'slider_thin': ['Тонкий', 'Thin'],
  'slider_smooth': ['Плавный', 'Smooth'],
  'slider_wave': ['Волновой', 'Waveform'],
  'slider_squiggly': ['Волнистый', 'Squiggly'],
  'cover_accent': ['Цвет обложки в плеере', 'Cover color in player'],
  'cover_accent_sub': ['Фон и акценты берутся с обложки трека', 'Background and accents come from the cover'],
  'cover_shape': ['Вид обложки', 'Cover shape'],
  'shape_circle': ['Круглая', 'Circle'],
  'shape_square': ['Квадрат', 'Rounded'],
  'show_next': ['Показывать «Далее»', 'Show “Next”'],
  'show_next_sub': ['Название следующего трека под исполнителем', 'Next track title under the artist'],
  'mini_player': ['Мини-плеер', 'Mini player'],
  'audio': ['Аудио', 'Audio'],
  'crossfade': ['Кроссфейд', 'Crossfade'],
  'crossfade_sub': ['Трек плавно затухает и появляется. Не работает при повторе одного трека', 'Tracks fade out and in. Disabled when repeating one track'],
  'on_notification': ['При получении уведомления', 'On notification'],
  'int_none': ['Ничего не делать', 'Do nothing'],
  'int_pause': ['Пауза', 'Pause'],
  'int_duck': ['Тише', 'Lower volume'],
  'general': ['Основные', 'General'],
  'music_folder': ['Папка с музыкой', 'Music folder'],
  'folder_all': ['Вся память устройства', 'Whole device'],
  'folder_reset': ['Сбросить на всю память', 'Reset to whole device'],
  'resume_last': ['Последний трек', 'Last track'],
  'resume_last_sub': ['Предлагать продолжить с места остановки', 'Offer to continue where you left off'],
  'stats': ['Статистика', 'Statistics'],
  'language': ['Язык', 'Language'],
  'about': ['О программе', 'About'],
  'version': ['Версия', 'Version'],
  'made_by': ['Сделано {name}', 'Made by {name}'],
  'resume_title': ['Продолжить прослушивание?', 'Continue listening?'],
  'resume_body': ['«{title}» с {time}', '“{title}” from {time}'],
  'continue': ['Продолжить', 'Continue'],
  'no': ['Нет', 'No'],
  'stat_tracks': ['Прослушано треков', 'Tracks played'],
  'stat_minutes': ['Минут прослушано', 'Minutes listened'],
  'stat_avg': ['Треков в день (примерно)', 'Tracks per day (approx.)'],
  'stat_best': ['Самый активный день', 'Most active day'],
  'stat_best_val': ['{date} · {min} мин', '{date} · {min} min'],
  'stat_streak': ['Серия', 'Streak'],
  'stat_streak_sub': ['дн. подряд · обновляется в 12:00', 'days in a row · resets at 12:00'],
  'no_data': ['Пока нет данных', 'No data yet'],
};

extension Tr on BuildContext {
  String get lang => Localizations.localeOf(this).languageCode == 'ru' ? 'ru' : 'en';

  String tr(String key, [Map<String, Object>? args]) {
    var v = _s[key]?[lang == 'ru' ? 0 : 1] ?? key;
    args?.forEach((k, val) => v = v.replaceAll('{$k}', '$val'));
    return v;
  }

  String tracksCount(int n) {
    if (lang == 'ru') {
      final m10 = n % 10, m100 = n % 100;
      final w = (m10 == 1 && m100 != 11)
          ? 'трек'
          : (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14))
              ? 'трека'
              : 'треков';
      return '$n $w';
    }
    return '$n ${n == 1 ? 'track' : 'tracks'}';
  }

  String durationText(Duration d) {
    final h = d.inHours, m = d.inMinutes.remainder(60);
    if (lang == 'ru') return h > 0 ? '$h ч $m мин' : '${d.inMinutes} мин';
    return h > 0 ? '$h h $m min' : '${d.inMinutes} min';
  }
}

extension TrackText on Track {
  String artistText(BuildContext c) => artist.isEmpty ? c.tr('unknown_artist') : artist;
}

extension PlaylistText on Playlist {
  String displayName(BuildContext c) => isFavorites ? c.tr('favorites') : name;
}
