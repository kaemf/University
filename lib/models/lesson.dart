// Data models for a parsed schedule.
//
// The ZTU site renders the schedule as several HTML tables, one per named
// week ("Тиждень 1", "Тиждень 2", and a special non-periodic "Тиждень 0").
// Rows are pairs (numbered time slots), columns are weekdays. The site marks
// the current day with the CSS class "selected" and a "сьогодні" badge, so we
// anchor the week rotation on that instead of guessing parity.

class Lesson {
  final String weekName; // "1", "2", "0"
  final int weekday; // 1 = Monday ... 7 = Sunday
  final int pairNumber; // 1..8
  final String timeStart; // "08:30"
  final String timeEnd; // "09:50"
  final String subject;
  final String type; // Лекція / Практичне / Не визначено ...
  final String teacher; // may join several with ", "
  final String room;

  const Lesson({
    required this.weekName,
    required this.weekday,
    required this.pairNumber,
    required this.timeStart,
    required this.timeEnd,
    required this.subject,
    required this.type,
    required this.teacher,
    required this.room,
  });

  Map<String, dynamic> toJson() => {
        'weekName': weekName,
        'weekday': weekday,
        'pairNumber': pairNumber,
        'timeStart': timeStart,
        'timeEnd': timeEnd,
        'subject': subject,
        'type': type,
        'teacher': teacher,
        'room': room,
      };

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        weekName: j['weekName'] as String,
        weekday: j['weekday'] as int,
        pairNumber: j['pairNumber'] as int,
        timeStart: j['timeStart'] as String,
        timeEnd: j['timeEnd'] as String,
        subject: j['subject'] as String,
        type: j['type'] as String,
        teacher: j['teacher'] as String,
        room: j['room'] as String,
      );
}

class Schedule {
  final String groupName;
  final List<Lesson> lessons;

  /// Name of the week the site marked as containing "today" ("1"/"2"/"0"),
  /// and the weekday it marked as today. Used to anchor week rotation.
  final String? currentWeekName;
  final int? currentWeekday;
  final DateTime fetchedAt;

  const Schedule({
    required this.groupName,
    required this.lessons,
    required this.currentWeekName,
    required this.currentWeekday,
    required this.fetchedAt,
  });

  /// Week names present, in display order: 1, 2, then 0 (special) last.
  List<String> get weekNames {
    final set = {for (final l in lessons) l.weekName};
    final ordered = ['1', '2'].where(set.contains).toList();
    if (set.contains('0')) ordered.add('0');
    for (final w in set) {
      if (!ordered.contains(w)) ordered.add(w);
    }
    return ordered;
  }

  List<Lesson> forDay(String weekName, int weekday) {
    final list = lessons
        .where((l) => l.weekName == weekName && l.weekday == weekday)
        .toList()
      ..sort((a, b) => a.pairNumber.compareTo(b.pairNumber));
    return list;
  }

  List<String> get subjects {
    final set = <String>{for (final l in lessons) l.subject};
    final list = set.toList()..sort();
    return list;
  }

  Map<String, dynamic> toJson() => {
        'groupName': groupName,
        'currentWeekName': currentWeekName,
        'currentWeekday': currentWeekday,
        'fetchedAt': fetchedAt.toIso8601String(),
        'lessons': lessons.map((l) => l.toJson()).toList(),
      };

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
        groupName: j['groupName'] as String,
        currentWeekName: j['currentWeekName'] as String?,
        currentWeekday: j['currentWeekday'] as int?,
        fetchedAt: DateTime.parse(j['fetchedAt'] as String),
        lessons: (j['lessons'] as List)
            .map((e) => Lesson.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
