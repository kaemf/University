import 'package:home_widget/home_widget.dart';

import '../models/lesson.dart';
import 'lesson_status.dart';
import 'week_parity.dart';

/// Pushes an "agenda" to the home-screen widget: up to 5 slots starting from
/// the current/next lesson, then the following lessons today, then tomorrow.
/// Subject filters are applied so the widget matches the in-app view.
/// Safe to call from the background isolate (no Flutter UI).
class WidgetSync {
  static const androidProvider = 'ZtuWidgetProvider';
  static const qualifiedAndroid =
      'ua.edu.ztu.ztuschedule.ZtuWidgetProvider';
  static const iOSWidget = 'ScheduleWidget';
  static const slots = 5;

  static List<Lesson> _dayLessons(
    Schedule s,
    DateTime date,
    bool weekFlip,
    bool filterEnabled,
    Set<String> selected,
  ) {
    final week = WeekResolver.weekNameFor(date, s, flip: weekFlip);
    var list = s.forDay(week, date.weekday);
    if (filterEnabled) {
      list = list.where((l) => selected.contains(l.subject)).toList();
    }
    list.sort((a, b) => a.pairNumber.compareTo(b.pairNumber));
    return list;
  }

  static Future<void> push(
    Schedule? s, {
    required bool weekFlip,
    required bool filterEnabled,
    required Set<String> selected,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    // (lesson, state, progress, accent)
    final agenda = <(Lesson, String, int, bool)>[];

    if (s != null) {
      final td = _dayLessons(s, today, weekFlip, filterEnabled, selected);
      Lesson? current;
      final upcoming = <Lesson>[];
      for (final l in td) {
        final st = lessonProgress(l, today, now).status;
        if (st == LessonStatus.current) {
          current = l;
        } else if (st == LessonStatus.upcoming) {
          upcoming.add(l);
        }
      }
      if (current != null) {
        final p = (lessonProgress(current, today, now).progress * 100)
            .round()
            .clamp(0, 100);
        agenda.add((current, 'ЗАРАЗ', p, true));
      }
      // The very next lesson (whether later today or tomorrow's first) always
      // gets the "НАСТУПНА" focus + accent.
      var nextAssigned = false;
      for (var i = 0; i < upcoming.length; i++) {
        if (!nextAssigned) {
          nextAssigned = true;
          agenda.add((upcoming[i], 'НАСТУПНА', 0, true));
        } else {
          agenda.add((upcoming[i], 'ДАЛІ', 0, false));
        }
      }
      if (agenda.length < slots) {
        final tl =
            _dayLessons(s, tomorrow, weekFlip, filterEnabled, selected);
        for (var i = 0; i < tl.length && agenda.length < slots; i++) {
          if (!nextAssigned) {
            nextAssigned = true;
            agenda.add((tl[i], 'НАСТУПНА · ЗАВТРА', 0, true));
          } else {
            agenda.add((tl[i], 'ЗАВТРА', 0, false));
          }
        }
      }
    }

    Future<void> put(String k, String v) =>
        HomeWidget.saveWidgetData<String>(k, v);

    for (var i = 0; i < slots; i++) {
      if (i < agenda.length) {
        final (l, state, _, accent) = agenda[i];
        await put('w${i}_show', '1');
        await put('w${i}_state', state);
        await put('w${i}_title', l.subject);
        await put(
            'w${i}_sub',
            [
              if (l.type.isNotEmpty) l.type,
              if (!isHiddenRoom(l.room)) l.room,
            ].join(' · '));
        await put('w${i}_start', l.timeStart);
        await put('w${i}_end', l.timeEnd);
        await put('w${i}_pair', 'ПАРА ${l.pairNumber}');
        await put('w${i}_icon', lessonTypeKey(l.type));
        await put('w${i}_accent', accent ? '1' : '0');
      } else {
        await put('w${i}_show', '0');
        await put('w${i}_state', '');
        await put('w${i}_title', '');
        await put('w${i}_sub', '');
        await put('w${i}_start', '');
        await put('w${i}_end', '');
        await put('w${i}_pair', '');
        await put('w${i}_icon', 'event');
        await put('w${i}_accent', '0');
      }
    }
    final p0 = agenda.isNotEmpty ? agenda.first.$3 : 0;
    await HomeWidget.saveWidgetData<int>('w0_progress', p0);
    if (agenda.isEmpty) {
      await put('w0_show', '1');
      await put('w0_state', '');
      await put('w0_title', 'Немає пар');
      await put('w0_sub', '');
      await put('w0_start', '');
      await put('w0_end', '');
      await put('w0_pair', '');
      await put('w0_icon', 'event');
      await put('w0_accent', '0');
    }

    await HomeWidget.updateWidget(
      androidName: androidProvider,
      qualifiedAndroidName: qualifiedAndroid,
      iOSName: iOSWidget,
    );
  }
}
