import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import 'package:minlife_mobile/app/config.dart';

/// HTTP client untuk dipakai semua modul.
///
/// Menyediakan:
/// - request defaults
/// - timeouts
/// - status-code handling
/// - JSON decoding
///
/// So widgets only ever work with repositories and models.
///
/// PEMANGGILAN API untuk semua modul
/// ```dart
/// final apiClient = ApiClient();
///
/// /* Butuh:
/// - Repository (manggil API, terus return model, misalnya dalam bentuk list atau cuman 1 model)
/// - ApiService (ngarahin Reposistory ttg detail request HTTP yg dilakukan dengan ApiClient)
/// - tentunya Model-nya
/// Contoh ada di lib/modules/posts/, kayak gini: */
/// final posts = await PostsRepository(
///   PostsApiService(apiClient),
///   apiClient,
/// ).getPosts();
/// ```
class ApiClient {
  ApiClient({
    http.Client? client,
    Uri? baseUri,
    this._defaultHeaders,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? _createClient(),
       baseUri = baseUri ?? Uri.parse(_defaultBaseUrl);

  static http.Client _createClient() {
    final client = http.Client();
    if (kIsWeb) {
      (client as dynamic).withCredentials = true;
    }
    return client;
  }

  static const _defaultBaseUrl = kBaseUrl;
  final http.Client _client;
  final Map<String, String>? _defaultHeaders;
  final Uri baseUri;
  final Duration timeout;

  /// Fetches and decodes a JSON object from a path relative to [baseUri].
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _sendJson(
    'GET',
    path,
    queryParameters: queryParameters,
    headers: headers,
  );

  /// Sends a JSON POST request and decodes its JSON-object response.
  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _sendJson(
    'POST',
    path,
    body: body,
    queryParameters: queryParameters,
    headers: headers,
  );

  /// Sends a JSON PUT request and decodes its JSON-object response.
  Future<Map<String, dynamic>> putJson(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _sendJson(
    'PUT',
    path,
    body: body,
    queryParameters: queryParameters,
    headers: headers,
  );

  /// Sends a JSON PATCH request and decodes its JSON-object response.
  Future<Map<String, dynamic>> patchJson(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _sendJson(
    'PATCH',
    path,
    body: body,
    queryParameters: queryParameters,
    headers: headers,
  );

  /// Sends a JSON DELETE request and decodes its JSON-object response.
  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _sendJson(
    'DELETE',
    path,
    body: body,
    queryParameters: queryParameters,
    headers: headers,
  );

  /// Sends a multipart POST request.  Unlike [postJson], this preserves
  /// repeated field values (for example, a post's multiple tag IDs).
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, List<String>> fields,
    required List<ApiMultipartFile> files,
    Map<String, String>? headers,
  }) => _sendMultipart(
    'POST',
    path,
    fields: fields,
    files: files,
    headers: headers,
  );

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) async {
    final uri = _uri(path, queryParameters);
    try {
      final request = http.Request(method, uri)
        ..headers.addAll(_headers(headers));
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
      return _decodeObject(response);
    } on TimeoutException {
      throw ApiException(message: 'The request timed out.', uri: uri);
    } on http.ClientException catch (error) {
      throw ApiException(
        message: 'Could not reach the server.',
        uri: uri,
        cause: error,
      );
    } on FormatException catch (error) {
      throw ApiException(
        message: 'The server returned invalid JSON.',
        uri: uri,
        cause: error,
      );
    }
  }

  Future<Map<String, dynamic>> _sendMultipart(
    String method,
    String path, {
    required Map<String, List<String>> fields,
    required List<ApiMultipartFile> files,
    Map<String, String>? headers,
  }) async {
    final uri = _uri(path, null);
    final boundary = 'minlife-${DateTime.now().microsecondsSinceEpoch}';
    final body = BytesBuilder(copy: false);

    void writeText(String value) => body.add(utf8.encode(value));
    void writeField(String name, String value) {
      writeText('--$boundary\r\n');
      writeText(
        'Content-Disposition: form-data; name="${_escapeMultipart(name)}"\r\n\r\n',
      );
      writeText(value);
      writeText('\r\n');
    }

    for (final entry in fields.entries) {
      for (final value in entry.value) {
        writeField(entry.key, value);
      }
    }
    for (final file in files) {
      writeText('--$boundary\r\n');
      writeText(
        'Content-Disposition: form-data; name="${_escapeMultipart(file.field)}"; '
        'filename="${_escapeMultipart(file.filename)}"\r\n',
      );
      writeText('Content-Type: ${file.contentType}\r\n\r\n');
      body.add(file.bytes);
      writeText('\r\n');
    }
    writeText('--$boundary--\r\n');

    try {
      final request = http.Request(method, uri)
        ..headers.addAll(_headers(headers))
        ..headers['Content-Type'] = 'multipart/form-data; boundary=$boundary'
        ..bodyBytes = body.takeBytes();
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
      return _decodeObject(response);
    } on TimeoutException {
      throw ApiException(message: 'The request timed out.', uri: uri);
    } on http.ClientException catch (error) {
      throw ApiException(
        message: 'Could not reach the server.',
        uri: uri,
        cause: error,
      );
    } on FormatException catch (error) {
      throw ApiException(
        message: 'The server returned invalid JSON.',
        uri: uri,
        cause: error,
      );
    }
  }

  String _escapeMultipart(String value) =>
      value.replaceAll(RegExp(r'["\\\r\n]'), '_');

  Uri resolveUrl(String value) => baseUri.resolve(value);

  /// Call this when an injected, feature-scoped client is no longer needed.
  void close() => _client.close();

  Uri _uri(String path, Map<String, String>? queryParameters) =>
      baseUri.resolve(path).replace(queryParameters: queryParameters);

  Map<String, String> _headers(Map<String, String>? additionalHeaders) => {
    'Accept': 'application/json',
    ...?_defaultHeaders,
    ...?additionalHeaders,
  };

  Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        message: _errorMessage(response.body) ?? 'Request failed.',
        statusCode: response.statusCode,
        uri: response.request?.url ?? baseUri,
      );
    }

    if (response.body.trim().isEmpty) {
      return const {};
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object.');
    }
    return decoded;
  }

  String? _errorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final detail =
            decoded['detail'] ?? decoded['message'] ?? decoded['error'];
        return detail is String && detail.isNotEmpty ? detail : null;
      }
    } on FormatException {
      // Error pages are often HTML; use the status code instead of exposing it.
    }
    return null;
  }
}

/// An in-memory file submitted with [ApiClient.postMultipart].
class ApiMultipartFile {
  const ApiMultipartFile({
    required this.field,
    required this.filename,
    required this.bytes,
    this.contentType = 'application/octet-stream',
  });

  final String field;
  final String filename;
  final List<int> bytes;
  final String contentType;
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.uri,
    this.statusCode,
    this.cause,
  });

  final String message;
  final Uri uri;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'ApiException: $message';
}
