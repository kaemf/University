import '../models/group_info.dart';
import '../models/lesson.dart';
import 'cache.dart';
import 'schedule_api.dart';
import 'schedule_diff.dart';
import 'schedule_parser.dart';
import 'secure_store.dart';

enum RefreshResult { updated, unchanged, offline, authFailed }

/// Orchestrates auth + fetch + parse + cache. The UI talks only to this.
class ScheduleRepository {
  final ScheduleApi _api = ScheduleApi();
  final ScheduleParser _parser = ScheduleParser();
  final Cache _cache = Cache();
  final SecureStore _store = SecureStore();

  /// Set by [refresh] when the schedule changed: a short human summary of
  /// what changed (added/removed subjects), or null.
  String? lastChangeSummary;

  Future<bool> hasCredentials() async =>
      (await _store.readCredentials()) != null;

  Future<void> signIn(String login, String password) async {
    await _api.login(login, password);
    await _store.saveCredentials(login, password);
    await _cache.clearSessionData();
  }

  Future<void> signOut() async {
    await _store.clear();
    await _api.logout();
    await _cache.clearSessionData();
  }

  Future<int?> selectedGroupId() => _cache.selectedGroupId();

  Future<String?> selectedGroupName() => _cache.groupName();

  Future<void> selectGroup(int id, [String? name]) => _cache.setGroup(id, name);

  /// Returns the cached schedule immediately (may be null on first run).
  Future<Schedule?> cached() => _cache.loadSchedule();

  Future<(String?, RefreshResult?)> _fetchWithReauth(
    Future<String?> Function() fetcher,
  ) async {
    String? html;
    try {
      html = await fetcher();
    } catch (_) {
      return (null, RefreshResult.offline);
    }

    if (html == null) {
      final creds = await _store.readCredentials();
      if (creds == null) return (null, RefreshResult.authFailed);
      try {
        await _api.login(creds.login, creds.password);
        html = await fetcher();
      } catch (_) {
        return (null, RefreshResult.authFailed);
      }
      if (html == null) return (null, RefreshResult.authFailed);
    }

    return (html, null);
  }

  /// Fetches the list of groups from `/schedule/group/list`.
  Future<List<GroupInfo>> fetchGroups() async {
    final (html, err) = await _fetchWithReauth(_api.fetchGroupListHtml);
    if (err == RefreshResult.authFailed) {
      throw AuthException('Сесія недійсна — увійдіть знову');
    }
    if (html == null) {
      throw Exception('Не вдалося завантажити список груп');
    }
    return _parser.parseGroups(html);
  }

  /// Fetches fresh data. Re-logins automatically if the session expired.
  /// Returns whether the schedule changed (for the "schedule changed"
  /// notification) or why it could not refresh.
  Future<RefreshResult> refresh() async {
    final groupId = await _cache.groupId();
    final (html, err) =
        await _fetchWithReauth(() => _api.fetchGroupHtml(groupId));
    if (err != null || html == null) {
      return err ?? RefreshResult.offline;
    }

    final previousHtml = await _cache.loadRawHtml();
    final previous = await _cache.loadSchedule();
    final fallbackName = await _cache.groupName() ?? 'Група $groupId';
    final parsed = _parser.parse(html, fallbackName);
    await _cache.saveSchedule(parsed, html);
    if (parsed.groupName.isNotEmpty) {
      await _cache.setGroup(groupId, parsed.groupName);
    }

    if (html == previousHtml) {
      lastChangeSummary = null;
      return RefreshResult.unchanged;
    }
    final diff = diffSchedules(previous, parsed);
    lastChangeSummary = diff.summary;
    return RefreshResult.updated;
  }
}
