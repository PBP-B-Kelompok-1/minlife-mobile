import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/modules/announcements/data/announcement_session.dart';
import 'package:minlife_mobile/modules/users/models/user_models.dart';

/// An error from the API, with the per-field errors Django sent (if any).
class ApiException implements Exception {
  final String message;
  final Map<String, dynamic> errors;

  const ApiException(this.message, [this.errors = const {}]);

  @override
  String toString() => message;
}

/// All calls to /api/users/... in one place.
///
/// Login, register, logout and GETs go through [CookieRequest] (it stores the
/// session cookie). PATCH and DELETE are not supported by CookieRequest, so
/// those are sent with the same cookie headers through `package:http`.
class UsersApi {
  final CookieRequest request;
  final ApiClient apiClient;

  UsersApi(this.request, this.apiClient);

  String _url(String path) =>
      apiClient.resolveUrl('/api/v1/users/$path').toString();

  // ---------------------------------------------------------------- auth

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await request.login(_url('login/'), {
      'username': username,
      'password': password,
    });
    if (!request.loggedIn) {
      throw ApiException(response['message']?.toString() ?? 'Login failed.');
    }
    return Map<String, dynamic>.from(response);
  }

  Future<void> register({
    required String username,
    required String password1,
    required String password2,
    String email = '',
    String firstName = '',
    String lastName = '',
  }) async {
    final body = <String, String>{
      'username': username,
      'password1': password1,
      'password2': password2,
      if (email.isNotEmpty) 'email': email,
      if (firstName.isNotEmpty) 'first_name': firstName,
      if (lastName.isNotEmpty) 'last_name': lastName,
    };
    final response = await request.postJson(
      _url('register/'),
      jsonEncode(body),
    );
    if (response['status'] != true) {
      throw ApiException(
        response['message']?.toString() ?? 'Registration failed.',
        Map<String, dynamic>.from(response['errors'] ?? {}),
      );
    }
  }

  Future<void> logout({String? accountId}) =>
      AnnouncementSession(request, apiClient).signOut(accountId: accountId);

  // ------------------------------------------------------------ profiles

  Future<UserProfile> me() async =>
      UserProfile.fromJson(await _get('me/') as Map<String, dynamic>);

  Future<UserProfile> profile(String userId) async =>
      UserProfile.fromJson(await _get('$userId/') as Map<String, dynamic>);

  Future<List<UserSummary>> search(String query) async {
    final data = await _get('search/?q=${Uri.encodeQueryComponent(query)}');
    return _summaries(data);
  }

  Future<List<UserSummary>> following(String userId) async =>
      _summaries(await _get('$userId/following/'));

  Future<List<UserSummary>> followers(String userId) async =>
      _summaries(await _get('$userId/followers/'));

  // ----------------------------------------------------------- following

  Future<void> follow(String userId) => _send('POST', '$userId/follow/');

  Future<void> unfollow(String userId) => _send('DELETE', '$userId/follow/');

  // ------------------------------------------------------- edit / delete

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String bio,
  }) => _send(
    'PATCH',
    'me/',
    body: {'first_name': firstName, 'last_name': lastName, 'bio': bio},
  );

  Future<void> removeAvatar() => _send('PATCH', 'me/', body: {'avatar': null});

  Future<void> uploadAvatar(List<int> bytes, String filename) async {
    final client = _newClient();
    try {
      final req = http.MultipartRequest('PATCH', Uri.parse(_url('me/')))
        ..headers.addAll(_baseHeaders())
        ..files.add(
          http.MultipartFile.fromBytes('avatar', bytes, filename: filename),
        );
      final response = await http.Response.fromStream(await client.send(req));
      if (response.statusCode >= 400) throw _error(response);
    } finally {
      client.close();
    }
  }

  Future<void> deleteAccount() async {
    await _send('DELETE', 'me/');
    try {
      await request.logout(_url('logout/')); // reset the local cookie state
    } catch (_) {}
  }

  // -------------------------------------------------------- social links

  Future<void> addSocialLink(String platform, String url) => _send(
    'POST',
    'me/social-links/',
    body: {'platform': platform, 'url': url},
  );

  Future<void> updateSocialLink(int id, String url) =>
      _send('PATCH', 'me/social-links/$id/', body: {'url': url});

  Future<void> deleteSocialLink(int id) =>
      _send('DELETE', 'me/social-links/$id/');

  // ------------------------------------------------------------- helpers

  List<UserSummary> _summaries(dynamic data) => (data as List)
      .map((e) => UserSummary.fromJson(e as Map<String, dynamic>))
      .toList();

  Future<dynamic> _get(String path) async {
    final response = await request.get(_url(path));
    // errors come back as {'detail': '...'}
    if (response is Map && response['detail'] != null) {
      throw ApiException(response['detail'].toString());
    }
    return response;
  }

  http.Client _newClient() {
    final client = http.Client();
    if (kIsWeb) {
      (client as dynamic).withCredentials = true; // send the session cookie
    }
    return client;
  }

  /// The cookie headers CookieRequest collected at login (minus Content-Type).
  Map<String, String> _baseHeaders() {
    final headers = <String, String>{};
    request.headers.forEach((key, value) {
      if (key.toLowerCase() != 'content-type') headers[key] = value;
    });
    return headers;
  }

  Future<void> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final client = _newClient();
    try {
      final req = http.Request(method, Uri.parse(_url(path)))
        ..headers.addAll(_baseHeaders());
      if (body != null) {
        req.headers['Content-Type'] = 'application/json; charset=UTF-8';
        req.body = jsonEncode(body);
      }
      final response = await http.Response.fromStream(await client.send(req));
      if (response.statusCode >= 400) throw _error(response);
    } finally {
      client.close();
    }
  }

  ApiException _error(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map) {
        if (data['detail'] != null) {
          return ApiException(data['detail'].toString());
        }
        final parts = <String>[];
        data.forEach((key, value) {
          parts.add(value is List ? value.join(' ') : value.toString());
        });
        return ApiException(parts.join('\n'), Map<String, dynamic>.from(data));
      }
      if (data is List) return ApiException(data.join(' '));
    } catch (_) {}
    return ApiException('Request failed (${response.statusCode}).');
  }
}
