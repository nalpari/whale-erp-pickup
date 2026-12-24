import 'store_models.dart';

const _days = {
  'MON': '월',
  'TUE': '화',
  'WED': '수',
  'THU': '목',
  'FRI': '금',
  'SAT': '토',
  'SUN': '일',
};

/// 영업시간 줄(SIF-10 · 15). 같은 시간의 요일을 월 → 일 순서로 모은다 — 「월화수목 07:30~21:00」.
/// 정기 휴무와 시각을 넣지 않은 요일은 제외한다.
List<String> hoursLines(List<DayHours> hours) {
  final byTime = <String, String>{};
  for (final day in _days.keys) {
    final h = hours.where((h) => h.day == day).firstOrNull;
    if (h == null || h.isRegularHoliday) continue;
    final time = h.isOpen24Hours
        ? '24시간'
        : h.openTime == null || h.closeTime == null
        ? null
        : '${h.openTime}~${h.closesNextDay ? '익일 ' : ''}${h.closeTime}';
    if (time == null) continue;
    byTime[time] = '${byTime[time] ?? ''}${_days[day]}';
  }
  return [for (final e in byTime.entries) '${e.value} ${e.key}'];
}

/// 휴무일 줄(SIF-11). 영업시간이 없으면 줄을 표시하지 않는다(null).
String? holidayText(List<DayHours> hours) {
  if (hoursLines(hours).isEmpty) return null;
  final off = [
    for (final day in _days.keys)
      if (hours.any((h) => h.day == day && h.isRegularHoliday)) _days[day]!,
  ];
  return off.isEmpty ? '연중무휴' : off.join(', ');
}

/// 브레이크 타임 줄 — 값이 있는 묶음만, 자정을 넘으면 「23:30~익일 00:30」.
List<String> breakLines(TimeRange? weekday, TimeRange? weekend) => [
  for (final (label, r) in [('평일', weekday), ('주말', weekend)])
    if (r != null)
      '$label ${r.start}~${r.end.compareTo(r.start) <= 0 ? '익일 ' : ''}${r.end}',
];
