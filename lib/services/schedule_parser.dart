import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/group_info.dart';
import '../models/lesson.dart';

/// Parses the ZTU schedule HTML into a [Schedule].
///
/// This is the single fragile point of the app: if the university changes the
/// page markup, only this file needs adjusting. Calibrated against a real
/// authenticated page (see test/fixtures/schedule_sample.html).
///
/// Structure: several `div.wrapper`, each with an `<h2>Тиждень N</h2>` and a
/// `<table class="schedule">`. Header row holds weekday names (the current day
/// carries class `selected` and a "сьогодні" badge). Body rows are pairs:
/// `th.hour-name` has `.name` (pair number) and `.full-name` (time range);
/// each `td` may hold `.pairs > .pair` blocks with `.subject`, `.activity-tag`
/// (type + `.room`) and `.teacher` (one or more names). `.flow-groups` lists
/// other groups sharing the lesson and is ignored.
class ScheduleParser {
  static const _weekdays = {
    'понеділок': 1,
    'вівторок': 2,
    'середа': 3,
    'четвер': 4,
    'ятниця': 5, // matches П'ятниця / Пʼятниця regardless of apostrophe
    'субота': 6,
    'неділя': 7,
  };

  Schedule parse(String htmlSource, String fallbackGroupName) {
    final doc = html_parser.parse(htmlSource);

    final groupName =
        _clean(doc.querySelector('.group-name')?.text ?? '') .isEmpty
            ? fallbackGroupName
            : _clean(doc.querySelector('.group-name')!.text);

    final lessons = <Lesson>[];
    String? currentWeekName;
    int? currentWeekday;

    final wrappers = doc.querySelectorAll('.wrapper');
    for (final wrapper in wrappers) {
      final table = wrapper.querySelector('table.schedule');
      if (table == null) continue;
      final weekName = _weekName(wrapper.querySelector('h2')?.text ?? '');

      final rows = table.querySelectorAll('tr');
      if (rows.isEmpty) continue;

      // Header: map column index -> weekday; detect the "selected" day.
      final dayByCol = <int, int>{};
      final headerCells = rows.first.children;
      for (var c = 0; c < headerCells.length; c++) {
        final th = headerCells[c];
        if (!th.classes.contains('day-name')) continue;
        final wd = _matchWeekday(th.text);
        if (wd == null) continue;
        dayByCol[c] = wd;
        if (th.classes.contains('selected')) {
          currentWeekName = weekName;
          currentWeekday = wd;
        }
      }

      for (final row in rows.skip(1)) {
        final cells = row.children;
        if (cells.isEmpty) continue;
        final header = cells.first;
        final pairNumber =
            int.tryParse(_clean(header.querySelector('.name')?.text ?? '')) ??
                0;
        final (tStart, tEnd) =
            _splitTime(header.querySelector('.full-name')?.text ?? '');

        for (var c = 1; c < cells.length; c++) {
          final weekday = dayByCol[c];
          if (weekday == null) continue;
          final cell = cells[c];
          for (final pair in cell.querySelectorAll('.pair')) {
            final subject = _clean(pair.querySelector('.subject')?.text ?? '');
            if (subject.isEmpty) continue;
            final tag = pair.querySelector('.activity-tag');
            final room =
                _clean(pair.querySelector('.room')?.text ?? '');
            final type = _activityType(tag, room);
            final teacher = pair
                .querySelectorAll('.teacher a')
                .map((a) => _clean(a.text))
                .where((t) => t.isNotEmpty)
                .join(', ');

            lessons.add(Lesson(
              weekName: weekName,
              weekday: weekday,
              pairNumber: pairNumber,
              timeStart: tStart,
              timeEnd: tEnd,
              subject: subject,
              type: type,
              teacher: teacher,
              room: room,
            ));
          }
        }
      }
    }

    return Schedule(
      groupName: groupName,
      lessons: lessons,
      currentWeekName: currentWeekName,
      currentWeekday: currentWeekday,
      fetchedAt: DateTime.now(),
    );
  }

  String _weekName(String h2) {
    final m = RegExp(r'(\d+)').firstMatch(h2);
    return m?.group(1) ?? _clean(h2);
  }

  int? _matchWeekday(String raw) {
    final s = raw.toLowerCase();
    for (final e in _weekdays.entries) {
      if (s.contains(e.key)) return e.value;
    }
    return null;
  }

  (String, String) _splitTime(String raw) {
    final m = RegExp(r'(\d{1,2}[:.]\d{2})\s*[-–—]\s*(\d{1,2}[:.]\d{2})')
        .firstMatch(raw);
    if (m == null) return ('', '');
    return (
      m.group(1)!.replaceAll('.', ':'),
      m.group(2)!.replaceAll('.', ':')
    );
  }

  /// activity-tag text looks like "Практичне, ауд. Дист.". The type is the
  /// part before the first comma, with the room text removed.
  String _activityType(Element? tag, String room) {
    if (tag == null) return '';
    var txt = _clean(tag.text);
    if (room.isNotEmpty) txt = txt.replaceAll(room, ' ');
    final comma = txt.indexOf(',');
    if (comma >= 0) txt = txt.substring(0, comma);
    return _clean(txt);
  }

  /// Parses `/schedule/group/list` HTML into a deduplicated list of groups.
  List<GroupInfo> parseGroups(String htmlSource) {
    final doc = html_parser.parse(htmlSource);
    final groups = <GroupInfo>[];
    final seenIds = <int>{};

    void addAnchor(Element a, String faculty, String course) {
      final id = int.tryParse(a.attributes['data-id']?.trim() ?? '') ??
          _idFromHref(a.attributes['href']);
      if (id == null || !seenIds.add(id)) return;
      final rawName = a.attributes['data-group'] ?? a.text;
      final name = _clean(rawName);
      if (name.isEmpty) return;
      groups.add(GroupInfo(
        id: id,
        name: name,
        faculty: faculty,
        course: course,
      ));
    }

    for (final fac in doc.querySelectorAll('.accordion-item[data-dir-group]')) {
      final faculty = _clean(fac.querySelector('.gl-fac-name')?.text ?? '');
      for (final courseEl in fac.querySelectorAll('section.gl-course')) {
        final course =
            _clean(courseEl.querySelector('.gl-course-title')?.text ?? '');
        for (final a in courseEl.querySelectorAll('.gl-groups a')) {
          addAnchor(a, faculty, course);
        }
      }
    }

    if (groups.isEmpty) {
      for (final a in doc.querySelectorAll('a[href*="/schedule/group?id="]')) {
        addAnchor(a, '', '');
      }
    }

    return groups;
  }

  int? _idFromHref(String? href) {
    if (href == null) return null;
    final m = RegExp(r'[?&]id=(\d+)').firstMatch(href);
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  String _clean(String s) => s
      .replaceAll(' ', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
