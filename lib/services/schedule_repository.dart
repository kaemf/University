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
  }

  Future<void> signOut() async {
    await _store.clear();
    await _api.logout();
  }

  /// Returns the cached schedule immediately (may be null on first run).
  Future<Schedule?> cached() => _cache.loadSchedule();

  /// Fetches fresh data. Re-logins automatically if the session expired.
  /// Returns whether the schedule changed (for the "schedule changed"
  /// notification) or why it could not refresh.
  Future<RefreshResult> refresh() async {
    final groupId = await _cache.groupId();
    String? html;
    try {
      html = await _api.fetchGroupHtml(groupId);
    } catch (_) {
      return RefreshResult.offline;
    }

    if (html == null) {
      // Session expired -> try to re-login with stored credentials.
      final creds = await _store.readCredentials();
      if (creds == null) return RefreshResult.authFailed;
      try {
        await _api.login(creds.login, creds.password);
        html = await _api.fetchGroupHtml(groupId);
      } catch (_) {
        return RefreshResult.authFailed;
      }
      if (html == null) return RefreshResult.authFailed;
    }

    final previousHtml = await _cache.loadRawHtml();
    final previous = await _cache.loadSchedule();
    final parsed = _parser.parse(html, 'КНм-25-1');
    await _cache.saveSchedule(parsed, html);

    if (html == previousHtml) {
      lastChangeSummary = null;
      return RefreshResult.unchanged;
    }
    final diff = diffSchedules(previous, parsed);
    lastChangeSummary = diff.summary;
    return RefreshResult.updated;
  }
}
