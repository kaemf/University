import '../models/lesson.dart';

enum LessonStatus { past, current, upcoming }

class LessonProgress {
  final LessonStatus status;

  /// 0..1 fraction elapsed (only meaningful when [status] is current).
  final double progress;

  /// Time until start (upcoming) or until end (current).
  final Duration remaining;

  const LessonProgress(this.status, this.progress, this.remaining);
}

DateTime _at(DateTime date, String hhmm) {
  final p = hhmm.split(':');
  if (p.length != 2) return DateTime(date.year, date.month, date.day);
  return DateTime(date.year, date.month, date.day,
      int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0);
}

/// Status of [lesson] on [date] relative to [now]. Caller should only treat
/// the result as "live" when [date] is actually today.
LessonProgress lessonProgress(Lesson lesson, DateTime date, DateTime now) {
  final start = _at(date, lesson.timeStart);
  final end = _at(date, lesson.timeEnd);
  if (now.isBefore(start)) {
    return LessonProgress(LessonStatus.upcoming, 0, start.difference(now));
  }
  if (now.isAfter(end)) {
    return const LessonProgress(LessonStatus.past, 1, Duration.zero);
  }
  final total = end.difference(start).inSeconds;
  final done = now.difference(start).inSeconds;
  final frac = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
  return LessonProgress(
      LessonStatus.current, frac, end.difference(now));
}

String humanDuration(Duration d) {
  if (d.inMinutes < 1) return 'менше хв';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h > 0) return '$hгод $mхв';
  return '$mхв';
}

/// Distance-learning room values carry no real location — hide them.
bool isHiddenRoom(String room) {
  final r = room.trim().toLowerCase();
  return r.isEmpty || r.contains('дист');
}

/// Coarse kind of a lesson by its activity type — used to pick an icon both
/// in-app and in the home-screen widget. Pure (no Flutter import).
String lessonTypeKey(String type) {
  final t = type.toLowerCase();
  if (t.contains('лекц')) return 'lecture';
  if (t.contains('практ')) return 'practice';
  if (t.contains('лаб')) return 'lab';
  if (t.contains('семінар') || t.contains('семинар')) return 'seminar';
  if (t.contains('консульт')) return 'consult';
  if (t.contains('екзам') || t.contains('залік') || t.contains('зал.')) {
    return 'exam';
  }
  return 'event';
}
