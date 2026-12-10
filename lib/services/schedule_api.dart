import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';

/// Thrown when credentials are rejected by the site.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// Low-level network access to rozklad.ztu.edu.ua.
///
/// The site has no JSON API. All schedule data is behind a session-cookie
/// login. Flow:
///   1. GET  /schedule/users/login      -> sets PHPSESSID cookie
///   2. POST /schedule/users/login      with login & password (no CSRF token)
///   3. GET  `/schedule/group?id=<id>`  -> HTML schedule (302 to login if not
///      authenticated; cookie lives ~30 days)
class ScheduleApi {
  static const _base = 'https://rozklad.ztu.edu.ua';
  static const _loginPath = '/schedule/users/login';
  static const _groupListPath = '/schedule/group/list';

  late final Dio _dio;
  late final PersistCookieJar _jar;
  bool _ready = false;

  Future<void> _ensureInit() async {
    if (_ready) return;
    final dir = await getApplicationSupportDirectory();
    _jar = PersistCookieJar(storage: FileStorage('${dir.path}/.cookies'));
    _dio = Dio(BaseOptions(
      baseUrl: _base,
      followRedirects: false,
      validateStatus: (s) => s != null && s < 500,
      headers: {
        HttpHeaders.userAgentHeader:
            'Mozilla/5.0 (compatible; ZTUSchedule/1.0)',
      },
    ));
    _dio.interceptors.add(CookieManager(_jar));
    (_dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () =>
        HttpClient()..badCertificateCallback = (c, h, p) => false;
    _ready = true;
  }

  /// Performs a fresh login. Throws [AuthException] on bad credentials.
  Future<void> login(String username, String password) async {
    await _ensureInit();
    await _jar.deleteAll();
    // Step 1: obtain PHPSESSID.
    await _dio.get(_loginPath);
    // Step 2: submit the form.
    final resp = await _dio.post(
      _loginPath,
      data: {'login': username, 'password': password},
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        followRedirects: false,
      ),
    );
    // Success path on this site is a 302 redirect away from the login page.
    // A 200 means the login form was re-rendered with an error.
    final ok = resp.statusCode == 302 &&
        !(resp.headers.value('location')?.contains('login') ?? false);
    if (!ok) {
      throw AuthException('Невірний логін або пароль');
    }
  }

  /// Fetches raw HTML from an authenticated [path]. Returns null if the
  /// session expired (caller should re-login and retry).
  Future<String?> _fetchAuthenticatedHtml(String path) async {
    await _ensureInit();
    final resp = await _dio.get(path);
    if (resp.statusCode == 302) return null; // session expired
    final body = resp.data;
    if (body is! String) return null;
    if (_looksLikeLoginPage(body)) return null;
    return body;
  }

  bool _looksLikeLoginPage(String html) =>
      html.contains('name="login"') && html.contains('name="password"');

  /// Fetches the raw schedule HTML for a group id. Returns null if the
  /// session expired (caller should re-login and retry).
  Future<String?> fetchGroupHtml(int groupId) =>
      _fetchAuthenticatedHtml('/schedule/group?id=$groupId');

  /// Fetches the raw HTML of `/schedule/group/list`. Returns null if the
  /// session expired.
  Future<String?> fetchGroupListHtml() =>
      _fetchAuthenticatedHtml(_groupListPath);

  Future<void> logout() async {
    await _ensureInit();
    await _jar.deleteAll();
  }
}
