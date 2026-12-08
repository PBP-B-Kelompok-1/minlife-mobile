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

  bool get loggedIn => _request.loggedIn;
  String? get accountId => loggedIn ? _accountId : null;

  Map<String, String> get headers {
    if (!loggedIn) return const {};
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
    if (!loggedIn) return;
    try {
      final account = await _api.getJson('/api/v1/users/me/', headers: headers);
      _accountId = account['id'] as String?;
    } on ApiException catch (error) {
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
    _request.loggedIn = false;
    _request.jsonData = {};
    _request.cookies.clear();
    _request.headers.remove('cookie');
    await _request.local.remove('cookies');
  }
}
