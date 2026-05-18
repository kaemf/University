import '../models/lesson.dart';

/// Difference between an old and a new schedule, expressed in terms the user
/// cares about: which subjects appeared / disappeared and how many slots had
/// their details (time / room / teacher / type) changed.
class ScheduleDiff {
  final Set<String> addedSubjects;
  final Set<String> removedSubjects;
  final int changedSlots;

  const ScheduleDiff(
      this.addedSubjects, this.removedSubjects, this.changedSlots);

  bool get hasChanges =>
      addedSubjects.isNotEmpty ||
      removedSubjects.isNotEmpty ||
      changedSlots > 0;

  /// Short human summary for a notification body (Ukrainian), or null if
  /// nothing meaningful changed.
  String? get summary {
    final parts = <String>[];
    if (addedSubjects.isNotEmpty) {
      parts.add('З\'явилось: ${_join(addedSubjects)}');
    }
    if (removedSubjects.isNotEmpty) {
      parts.add('Зникло: ${_join(removedSubjects)}');
    }
    if (parts.isEmpty && changedSlots > 0) {
      parts.add('Оновлено деталей: $changedSlots');
    }
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  static String _join(Set<String> s) {
    final list = s.toList();
    if (list.length <= 3) return list.join(', ');
    return '${list.take(3).join(', ')} +${list.length - 3}';
  }
}

String _slotKey(Lesson l) =>
    '${l.weekName}|${l.weekday}|${l.pairNumber}|${l.subject}';

ScheduleDiff diffSchedules(Schedule? oldS, Schedule newS) {
  if (oldS == null) {
    return const ScheduleDiff({}, {}, 0);
  }
  final oldSlots = {for (final l in oldS.lessons) _slotKey(l): l};
  final newSlots = {for (final l in newS.lessons) _slotKey(l): l};

  final added = <String>{};
  final removed = <String>{};
  for (final e in newSlots.entries) {
    if (!oldSlots.containsKey(e.key)) added.add(e.value.subject);
  }
  for (final e in oldSlots.entries) {
    if (!newSlots.containsKey(e.key)) removed.add(e.value.subject);
  }

  // Same (week/day/pair + subject) slot but other fields changed.
  var changed = 0;
  final oldByDetail = {for (final l in oldS.lessons) _slotKey(l): l};
  for (final e in newSlots.entries) {
    final o = oldByDetail[e.key];
    if (o == null) continue;
    final n = e.value;
    if (o.type != n.type ||
        o.room != n.room ||
        o.teacher != n.teacher ||
        o.timeStart != n.timeStart ||
        o.timeEnd != n.timeEnd) {
      changed++;
    }
  }

  return ScheduleDiff(added, removed, changed);
}
