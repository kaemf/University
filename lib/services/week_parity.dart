import '../models/lesson.dart';

/// Resolves which named week ("1" or "2") applies to a given date.
///
/// Weeks 1 and 2 alternate every calendar week. We anchor the rotation on the
/// day the site itself marked as "today" (Schedule.currentWeekName at
/// Schedule.fetchedAt) rather than guessing parity. A manual [flip] swaps the
/// two in case the anchor is ever wrong. Week "0" is non-periodic and is not
/// produced here (it is shown separately).
class WeekResolver {
  static DateTime _monday(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  static int _weeksBetween(DateTime a, DateTime b) =>
      (_monday(b).difference(_monday(a)).inDays / 7).round();

  static String _other(String w) => w == '1' ? '2' : '1';

  static int _isoWeek(DateTime date) {
    final thursday = date.add(Duration(days: 3 - ((date.weekday + 6) % 7)));
    final firstThursday = DateTime(thursday.year, 1, 4);
    final firstWeekday = (firstThursday.weekday + 6) % 7;
    final week1Monday =
        firstThursday.subtract(Duration(days: firstWeekday));
    return 1 + (thursday.difference(week1Monday).inDays ~/ 7);
  }

  static String weekNameFor(DateTime date, Schedule s, {bool flip = false}) {
    final anchor = s.currentWeekName;
    String name;
    if (anchor == '1' || anchor == '2') {
      final delta = _weeksBetween(s.fetchedAt, date);
      name = delta.isEven ? anchor! : _other(anchor!);
    } else {
      name = _isoWeek(date).isEven ? '1' : '2';
    }
    return flip ? _other(name) : name;
  }
}
