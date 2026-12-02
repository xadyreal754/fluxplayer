import 'package:flutter/widgets.dart';
import 'l10n.dart';

// Строки вкладки «Серия» и новой темы. [ru, en]
const _x = <String, List<String>>{
  'tab_streak': ['Серия', 'Streak'],
  'theme_amoled': ['AMOLED', 'AMOLED'],
  'restore_title': ['Серия прервана', 'Streak lost'],
  'restore_prev': ['Серия была {n} дн.', 'It was {n} days'],
  'restore_btn': ['Возобновить серию', 'Restore streak'],
  'restore_left': ['Возобновлений в этом месяце: {left} из {total}', 'Restores this month: {left} of {total}'],
  'restore_cost': ['Пропущено дней: {g} — каждый стоит одно возобновление', 'Missed days: {g} — each costs one restore'],
  'restore_need': ['Не хватает возобновлений: нужно {g}, осталось {left}', 'Not enough restores: need {g}, {left} left'],
  'restore_done': ['Серия возобновлена', 'Streak restored'],
  'state_listened': ['Серия продолжалась', 'Streak day'],
  'state_restored': ['Возобновлено', 'Restored'],
  'state_missed': ['Серия оборвалась', 'Streak broken'],
  'state_today': ['Сегодня музыки ещё не было', 'No music yet today'],
  'state_none': ['Нет данных', 'No data'],
  'minutes_label': ['мин музыки', 'min of music'],
  'plays_label': ['треков прослушано', 'tracks played'],
  'track_of_day': ['Трек дня', 'Track of the day'],
  'stat_longest': ['Лучшая серия', 'Longest streak'],
  'days_short': ['дн.', 'days'],
};

const _months = [
  ['Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь', 'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'],
  ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
];
const _monthsGen = ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'];
const _weekdays = [
  ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'],
  ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
];

extension TrX on BuildContext {
  String x(String key, [Map<String, Object>? args]) {
    var v = _x[key]?[lang == 'ru' ? 0 : 1] ?? key;
    args?.forEach((k, val) => v = v.replaceAll('{$k}', '$val'));
    return v;
  }

  String streakLabel(int n) {
    if (lang != 'ru') return 'day streak';
    final m10 = n % 10, m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'день подряд';
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'дня подряд';
    return 'дней подряд';
  }

  String playsTimes(int n) {
    if (lang != 'ru') return '$n ${n == 1 ? 'play' : 'plays'}';
    final m10 = n % 10, m100 = n % 100;
    return (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) ? '$n раза' : '$n раз';
  }

  String monthName(int m) => _months[lang == 'ru' ? 0 : 1][m - 1];
  String weekdayShort(int i) => _weekdays[lang == 'ru' ? 0 : 1][i];
  String dateLabel(DateTime d) =>
      lang == 'ru' ? '${d.day} ${_monthsGen[d.month - 1]}' : '${_months[1][d.month - 1]} ${d.day}';
}
