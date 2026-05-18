import 'package:flutter/foundation.dart';

import '../models/lesson.dart';
import '../services/cache.dart';
import '../services/notifications.dart';
import '../services/schedule_repository.dart';
import '../services/week_parity.dart';
import '../services/widget_sync.dart';

enum LoadStatus { initial, loading, ready, error }

class AppState extends ChangeNotifier {
  final ScheduleRepository _repo = ScheduleRepository();
  final Cache _cache = Cache();

  Schedule? schedule;
  LoadStatus status = LoadStatus.initial;
  String? errorMessage;

  bool signedIn = false;
  bool filterEnabled = false;
  bool weekFlip = false;
  Set<String> selectedSubjects = {};

  Future<void> bootstrap() async {
    signedIn = await _repo.hasCredentials();
    filterEnabled = await _cache.filterEnabled();
    weekFlip = await _cache.parityFlip();
    selectedSubjects = await _cache.selectedSubjects();
    schedule = await _repo.cached();
    notifyListeners();
    await _syncWidget();
    if (signedIn) await refresh();
  }

  Future<bool> signIn(String login, String password) async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      await _repo.signIn(login, password);
      signedIn = true;
      await refresh();
      return true;
    } catch (e) {
      status = LoadStatus.error;
      errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    signedIn = false;
    schedule = null;
    status = LoadStatus.initial;
    notifyListeners();
  }

  Future<void> refresh() async {
    status = LoadStatus.loading;
    notifyListeners();
    final result = await _repo.refresh();
    schedule = await _repo.cached();
    if (result == RefreshResult.authFailed) {
      status = LoadStatus.error;
      errorMessage = 'Сесія недійсна — увійдіть знову';
      signedIn = false;
    } else if (schedule == null) {
      status = LoadStatus.error;
      errorMessage = result == RefreshResult.offline
          ? 'Немає зв\'язку і немає кешу'
          : 'Не вдалося завантажити розклад';
    } else {
      status = LoadStatus.ready;
      errorMessage = null;
      await _rescheduleTodayReminders();
      await _syncWidget();
    }
    notifyListeners();
  }

  Future<void> _syncWidget() async {
    await WidgetSync.push(
      schedule,
      weekFlip: weekFlip,
      filterEnabled: filterEnabled,
      selected: selectedSubjects,
    );
  }

  /// Named week ("1"/"2") that applies to [date], honoring the manual flip.
  String weekNameFor(DateTime date) {
    final s = schedule;
    if (s == null) return '1';
    return WeekResolver.weekNameFor(date, s, flip: weekFlip);
  }

  List<Lesson> lessonsFor(DateTime date) {
    final s = schedule;
    if (s == null) return const [];
    var list = s.forDay(weekNameFor(date), date.weekday);
    if (filterEnabled) {
      list = list.where((l) => selectedSubjects.contains(l.subject)).toList();
    }
    return list;
  }

  List<Lesson> lessonsForWeekDay(String weekName, int weekday) {
    final s = schedule;
    if (s == null) return const [];
    var list = s.forDay(weekName, weekday);
    if (filterEnabled) {
      list = list.where((l) => selectedSubjects.contains(l.subject)).toList();
    }
    return list;
  }

  Future<void> setFilterEnabled(bool v) async {
    filterEnabled = v;
    await _cache.setFilterEnabled(v);
    notifyListeners();
    await _syncWidget();
  }

  Future<void> toggleSubject(String subject) async {
    if (!selectedSubjects.add(subject)) selectedSubjects.remove(subject);
    await _cache.setSelectedSubjects(selectedSubjects);
    notifyListeners();
    await _syncWidget();
  }

  Future<void> setWeekFlip(bool v) async {
    weekFlip = v;
    await _cache.setParityFlip(v);
    notifyListeners();
    await _syncWidget();
  }

  Future<void> _rescheduleTodayReminders() async {
    final today = DateTime.now();
    await Notifications.scheduleDayReminders(today, lessonsFor(today));
  }
}
