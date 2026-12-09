import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_push.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

/// Uses the Users module's CookieRequest when the app provides it.
class AnnouncementSession {
  AnnouncementSession(this._request, this._api);

  final CookieRequest _request;
  final ApiClient _api;
  String? _accountId;
  String? _webCsrfToken;

  bool get loggedIn => _request.loggedIn;
  String? get accountId => loggedIn ? _accountId : null;
  bool get canLoadCapabilities => !kIsWeb || _webCsrfToken != null;

  Map<String, String> get headers {
    if (!loggedIn) return const {};
    if (kIsWeb) return {'X-CSRFToken': ?_webCsrfToken};
    final cookie = _request.headers['cookie'];
    final csrf = _request.cookies['csrftoken']?.value;
    return {
      'Cookie': ?cookie,
      'X-CSRFToken': ?csrf,
      // Django checks the source of unsafe HTTPS requests even on native clients.
      'Origin': _api.baseUri.origin,
    };
  }

  Future<void> restore() async {
    await _request.init();
    if (!kIsWeb && !loggedIn) return;
    try {
      final account = await _api.getJson(
        kIsWeb
            ? '${AnnouncementsRepository.path}web-session/'
            : '/api/v1/users/me/',
        headers: kIsWeb ? null : headers,
      );
      _accountId = account['id'] as String?;
      if (kIsWeb) {
        _webCsrfToken = account['csrf_token'] as String?;
        _request.loggedIn = _accountId != null;
      }
    } on ApiException catch (error) {
      if (kIsWeb && error.statusCode == 404) {
        // A backend without the web session endpoint still supports public reads.
        _accountId = null;
        _webCsrfToken = null;
        return;
      }
      if (error.statusCode != 403 && error.statusCode != 401) rethrow;
      await _clearLocalSession();
    }
  }

  Future<void> signIn(String username, String password) async {
    final uri = _api.resolveUrl('/api/v1/users/login/');
    final result = await _request
        .login(uri.toString(), {'username': username, 'password': password})
        .timeout(_api.timeout);
    if (!loggedIn || result is! Map || result['status'] != true) {
      throw ApiException(message: 'Invalid username or password.', uri: uri);
    }
  }

  Future<void> signOut({String? accountId}) async {
    final currentAccountId = accountId ?? this.accountId;
    final push = AnnouncementPush.instance;
    if (loggedIn && currentAccountId != null && push != null) {
      final repository = AnnouncementsRepository(
        _api,
        sessionHeaders: () => headers,
      );
      await push.disable(repository, currentAccountId);
    }

    final uri = _api.resolveUrl('/api/v1/users/logout/');
    final response = await _request
        .logout(uri.toString())
        .timeout(_api.timeout);
    if (response is! Map || response['status'] != true || loggedIn) {
      throw ApiException(
        message: 'Could not sign out. Please retry.',
        uri: uri,
      );
    }
    await _clearLocalSession();
  }

  Future<void> _clearLocalSession() async {
    _accountId = null;
    _webCsrfToken = null;
    _request.loggedIn = false;
    _request.jsonData = {};
    _request.cookies.clear();
    _request.headers.remove('cookie');
    await _request.local.remove('cookies');
  }
}
