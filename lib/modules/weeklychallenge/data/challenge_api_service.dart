import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';

/// An API failure with a localized message and optional serializer field errors.
class ChallengeApiException implements Exception {
  /// Creates a challenge API exception.
  const ChallengeApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.cause,
  });

  /// Converts an HTTP error response into a localized exception.
  factory ChallengeApiException.fromResponse({
    required int statusCode,
    required String body,
    Object? cause,
  }) {
    final decoded = _decodeErrorBody(body);
    final fieldErrors = statusCode == 400 && decoded != null
        ? Map<String, dynamic>.from(decoded)
        : const <String, dynamic>{};

    return ChallengeApiException(
      message: _messageForStatus(statusCode, decoded),
      statusCode: statusCode,
      fieldErrors: fieldErrors,
      cause: cause,
    );
  }

  /// Converts a CookieRequest-decoded detail response into a localized error.
  factory ChallengeApiException.fromDetail(
    Map<String, dynamic> body, {
    Object? cause,
  }) {
    final detail = body['detail'];
    final statusCode = switch (detail) {
      'No active challenge.' || 'Not found.' => 404,
      'You do not have permission to perform this action.' => 403,
      _ => null,
    };
    final message = detail == 'No active challenge.'
        ? ChallengeStrings.noActiveChallenge
        : statusCode == null
        ? ChallengeStrings.errorGeneric
        : _messageForStatus(statusCode, body);

    return ChallengeApiException(
      message: message,
      statusCode: statusCode,
      cause: cause,
    );
  }

  /// Creates a localized network exception while retaining the original cause.
  factory ChallengeApiException.network(Object cause) => ChallengeApiException(
    message: ChallengeStrings.errorNetwork,
    cause: cause,
  );

  final String message;
  final int? statusCode;
  final Map<String, dynamic> fieldErrors;
  final Object? cause;

  /// Returns the localized message.
  @override
  String toString() => message;
}

/// Parses a JSON error body without performing any network request.
Map<String, dynamic>? _decodeErrorBody(String body) {
  if (body.trim().isEmpty) return null;

  try {
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}

/// Selects the user-facing message for a known HTTP status.
String _messageForStatus(int statusCode, Map<String, dynamic>? body) {
  switch (statusCode) {
    case 400:
      return ChallengeStrings.errorValidation;
    case 401:
      return ChallengeStrings.errorLoginRequired;
    case 403:
      return ChallengeStrings.errorForbidden;
    case 404:
      return body?['detail'] == 'No active challenge.'
          ? ChallengeStrings.noActiveChallenge
          : ChallengeStrings.errorNotFound;
    case 409:
      return ChallengeStrings.deleteProtected;
    default:
      return ChallengeStrings.errorGeneric;
  }
}

/// Sends challenge API requests using the app's Django session cookie.
class ChallengeApiService {
  /// Creates the service with the shared authentication and URL clients.
  ChallengeApiService(this.request, this.apiClient);

  final CookieRequest request;
  final ApiClient apiClient;

  /// Fetches a filtered, paginated challenge list.
  Future<Map<String, dynamic>> fetchChallenges({
    String status = 'open',
    String? query,
    int? page,
    int? pageSize,
  }) {
    final parameters = <String, String>{'status': status};
    if (query != null && query.trim().isNotEmpty) {
      parameters['q'] = query.trim();
    }
    if (page != null) parameters['page'] = '$page';
    if (pageSize != null) parameters['page_size'] = '$pageSize';
    return _getJson('', queryParameters: parameters);
  }

  /// Fetches the current challenge, or `null` when none is active.
  Future<Map<String, dynamic>?> fetchCurrentChallenge() async {
    try {
      return await _getJson('current/');
    } on ChallengeApiException catch (error) {
      if (error.statusCode == 404 &&
          error.message == ChallengeStrings.noActiveChallenge) {
        return null;
      }
      rethrow;
    }
  }

  /// Fetches create, change, and delete capabilities.
  Future<Map<String, dynamic>> fetchCapabilities() => _getJson('capabilities/');

  /// Fetches a challenge by its integer primary key.
  Future<Map<String, dynamic>> fetchChallenge(int challengeId) =>
      _getJson('$challengeId/');

  /// Fetches a page of submissions for a challenge.
  Future<Map<String, dynamic>> fetchSubmissions(
    int challengeId, {
    String sort = 'score',
    int? page,
    int? pageSize,
  }) {
    final parameters = <String, String>{'sort': sort};
    if (page != null) parameters['page'] = '$page';
    if (pageSize != null) parameters['page_size'] = '$pageSize';
    return _getJson('$challengeId/submissions/', queryParameters: parameters);
  }

  /// Creates a challenge with its complete writable JSON payload.
  Future<Map<String, dynamic>> createChallenge(Map<String, dynamic> body) =>
      _sendJson('POST', '', body: body);

  /// Updates a challenge, using PATCH only when [partial] is true.
  Future<Map<String, dynamic>> updateChallenge(
    int challengeId,
    Map<String, dynamic> body, {
    bool partial = false,
  }) => _sendJson(partial ? 'PATCH' : 'PUT', '$challengeId/', body: body);

  /// Deletes a challenge without attempting to decode its 204 response body.
  Future<void> deleteChallenge(int challengeId) async {
    await _sendJson('DELETE', '$challengeId/');
  }

  String _url(String path, {Map<String, String>? queryParameters}) => apiClient
      .resolveUrl('/api/v1/challenges/$path')
      .replace(queryParameters: queryParameters)
      .toString();

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    try {
      final response = await request.get(
        _url(path, queryParameters: queryParameters),
      );
      if (response is Map) {
        final data = Map<String, dynamic>.from(response);
        if (data.containsKey('detail')) {
          throw ChallengeApiException.fromDetail(data);
        }
        return data;
      }
      throw const ChallengeApiException(message: ChallengeStrings.errorGeneric);
    } on ChallengeApiException {
      rethrow;
    } on http.ClientException catch (error) {
      throw ChallengeApiException.network(error);
    } on FormatException catch (error) {
      throw ChallengeApiException(
        message: ChallengeStrings.errorGeneric,
        cause: error,
      );
    } catch (error) {
      throw ChallengeApiException(
        message: ChallengeStrings.errorGeneric,
        cause: error,
      );
    }
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final client = _newClient();
    try {
      final request = http.Request(method, Uri.parse(_url(path)))
        ..headers.addAll(_baseHeaders());
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=UTF-8';
        request.body = jsonEncode(body);
      }

      final response = await http.Response.fromStream(
        await client.send(request),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ChallengeApiException.fromResponse(
          statusCode: response.statusCode,
          body: response.body,
        );
      }
      if (response.statusCode == 204 || response.body.trim().isEmpty) {
        return const {};
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object.');
      }
      return decoded;
    } on ChallengeApiException {
      rethrow;
    } on http.ClientException catch (error) {
      throw ChallengeApiException.network(error);
    } on TimeoutException catch (error) {
      throw ChallengeApiException.network(error);
    } on FormatException catch (error) {
      throw ChallengeApiException(
        message: ChallengeStrings.errorGeneric,
        cause: error,
      );
    } catch (error) {
      throw ChallengeApiException(
        message: ChallengeStrings.errorGeneric,
        cause: error,
      );
    } finally {
      client.close();
    }
  }

  http.Client _newClient() {
    final client = http.Client();
    if (kIsWeb) {
      (client as dynamic).withCredentials = true;
    }
    return client;
  }

  Map<String, String> _baseHeaders() {
    final headers = <String, String>{};
    request.headers.forEach((key, value) {
      if (key.toLowerCase() != 'content-type') headers[key] = value;
    });
    return headers;
  }
}
