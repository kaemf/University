import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ztuschedule/models/lesson.dart';
import 'package:ztuschedule/services/schedule_diff.dart';
import 'package:ztuschedule/services/schedule_parser.dart';
import 'package:ztuschedule/services/week_parity.dart';

void main() {
  final html =
      File('test/fixtures/schedule_sample.html').readAsStringSync();
  final schedule = ScheduleParser().parse(html, 'fallback');

  test('group name and current-day markers', () {
    expect(schedule.groupName, 'КНм-25-1');
    expect(schedule.currentWeekName, '2');
    expect(schedule.currentWeekday, 1); // Понеділок marked "сьогодні"
  });

  test('week 1 lessons parsed with all fields', () {
    final mon = schedule.forDay('1', 1);
    expect(mon, hasLength(1));
    final l = mon.first;
    expect(l.subject, 'Психологія лідерства та етика взаємодії');
    expect(l.type, 'Практичне');
    expect(l.room, 'Дист.');
    expect(l.teacher, 'Дика Олена Сергіївна');
    expect(l.timeStart, '08:30');
    expect(l.timeEnd, '09:50');
    expect(l.pairNumber, 1);

    final tue = schedule.forDay('1', 2);
    expect(tue.single.subject, 'Мови інтелектуального аналізу даних');
    expect(tue.single.type, 'Лекція');
  });

  test('week 2 selected day lesson', () {
    final l = schedule.forDay('2', 1).single;
    expect(l.subject, 'Комп’ютерне проєктування');
  });

  test('week 0 special event: multi-teacher join, undefined type', () {
    final l = schedule.forDay('0', 2).single;
    expect(l.subject, 'Зустріч з гарантом освітньої програми');
    expect(l.type, 'Не визначено');
    expect(l.teacher,
        'Сугоняк Інна Іванівна, Левківський Віталій Леонідович');
  });

  test('flow-groups are ignored, subjects list complete', () {
    for (final l in schedule.lessons) {
      expect(l.subject.contains('КНм-25-1'), isFalse);
    }
    expect(schedule.subjects, hasLength(4));
  });

  test('schedule diff detects added/removed/changed', () {
    Lesson mk(String subj, {String room = 'к.1', String type = 'Лекція'}) =>
        Lesson(
          weekName: '1',
          weekday: 1,
          pairNumber: 1,
          timeStart: '08:30',
          timeEnd: '09:50',
          subject: subj,
          type: type,
          teacher: 'X',
          room: room,
        );
    final oldS = Schedule(
        groupName: 'G',
        lessons: [mk('Математика'), mk('Фізика')],
        currentWeekName: '1',
        currentWeekday: 1,
        fetchedAt: DateTime(2026, 5, 18));
    // Фізика removed, Хімія added, Математика room changed.
    final newS = Schedule(
        groupName: 'G',
        lessons: [mk('Математика', room: 'к.9'), mk('Хімія')],
        currentWeekName: '1',
        currentWeekday: 1,
        fetchedAt: DateTime(2026, 5, 25));
    final d = diffSchedules(oldS, newS);
    expect(d.addedSubjects, contains('Хімія'));
    expect(d.removedSubjects, contains('Фізика'));
    expect(d.changedSlots, 1);
    expect(d.summary, isNotNull);
    expect(diffSchedules(null, newS).hasChanges, isFalse);
  });

  test('week resolver anchors on selected day and rotates', () {
    // Pretend the page was fetched on a Monday; week "2" per the marker.
    final fetched = DateTime(2026, 5, 18); // Monday
    final s = Schedule(
      groupName: 'X',
      lessons: const [],
      currentWeekName: '2',
      currentWeekday: 1,
      fetchedAt: fetched,
    );
    expect(WeekResolver.weekNameFor(fetched, s), '2');
    expect(WeekResolver.weekNameFor(fetched.add(const Duration(days: 7)), s),
        '1');
    expect(WeekResolver.weekNameFor(fetched.add(const Duration(days: 14)), s),
        '2');
    expect(WeekResolver.weekNameFor(fetched, s, flip: true), '1');
  });

  test('group list parser extracts groups, faculty, course and deduplicates', () {
    final groupHtml =
        File('test/fixtures/group_list_sample.html').readAsStringSync();
    final groups = ScheduleParser().parseGroups(groupHtml);

    expect(groups, hasLength(4));
    final knm = groups.firstWhere((g) => g.id == 459);
    expect(knm.name, 'КНм-25-1');
    expect(knm.faculty, "Факультет інформаційно-комп'ютерних технологій");
    expect(knm.course, 'Магістри 2 курс');

    final okm = groups.firstWhere((g) => g.id == 536);
    expect(okm.name, 'ОКМ-6');
    expect(okm.course, '1 курс');

    final trimmed = groups.firstWhere((g) => g.id == 793);
    expect(trimmed.name, 'ЗPhd-F2-25-1');
  });
}
