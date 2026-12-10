import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/lesson.dart';

/// Local persistence: cached schedule (for offline / instant display),
/// the user's selected-subject filter, and the manual week-parity offset.
class Cache {
  static const _kSchedule = 'cached_schedule_json';
  static const _kRawHtml = 'cached_raw_html';
  static const _kSelected = 'selected_subjects';
  static const _kFilterOn = 'filter_enabled';
  static const _kParityFlip = 'parity_flip';
  static const _kGroupId = 'group_id';
  static const _kGroupName = 'group_name';

  Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  Future<void> saveSchedule(Schedule s, String rawHtml) async {
    final p = await _p;
    await p.setString(_kSchedule, jsonEncode(s.toJson()));
    await p.setString(_kRawHtml, rawHtml);
  }

  Future<Schedule?> loadSchedule() async {
    final p = await _p;
    final raw = p.getString(_kSchedule);
    if (raw == null) return null;
    try {
      return Schedule.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<String?> loadRawHtml() async => (await _p).getString(_kRawHtml);

  Future<Set<String>> selectedSubjects() async =>
      (await _p).getStringList(_kSelected)?.toSet() ?? <String>{};

  Future<void> setSelectedSubjects(Set<String> s) async =>
      (await _p).setStringList(_kSelected, s.toList());

  Future<bool> filterEnabled() async =>
      (await _p).getBool(_kFilterOn) ?? false;

  Future<void> setFilterEnabled(bool v) async =>
      (await _p).setBool(_kFilterOn, v);

  /// Manual flip if the heuristic numerator/denominator week is inverted.
  Future<bool> parityFlip() async => (await _p).getBool(_kParityFlip) ?? false;

  Future<void> setParityFlip(bool v) async =>
      (await _p).setBool(_kParityFlip, v);

  Future<int?> selectedGroupId() async => (await _p).getInt(_kGroupId);

  Future<int> groupId() async => (await selectedGroupId()) ?? 459;

  Future<void> setGroupId(int id) async => (await _p).setInt(_kGroupId, id);

  Future<String?> groupName() async => (await _p).getString(_kGroupName);

  Future<void> setGroup(int id, [String? name]) async {
    final p = await _p;
    await p.setInt(_kGroupId, id);
    final trimmed = name?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      await p.setString(_kGroupName, trimmed);
    } else {
      await p.remove(_kGroupName);
    }
  }

  Future<void> clearSessionData() async {
    final p = await _p;
    await p.remove(_kSchedule);
    await p.remove(_kRawHtml);
    await p.remove(_kGroupId);
    await p.remove(_kGroupName);
  }
}
