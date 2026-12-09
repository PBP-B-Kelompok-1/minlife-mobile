import 'dart:convert';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/modules/journal/models/journal_entry.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

class JournalApi {
  JournalApi(this.request, this.apiClient);

  final CookieRequest request;
  final ApiClient apiClient;

  String _url(String path) =>
      apiClient.resolveUrl('/api/v1/journal/$path').toString();

  Future<List<JournalEntry>> getMonth(int year, int month) async {
    final data = _check(
      await request.get(_url('month/?year=$year&month=$month')),
    );
    return (data['entries'] as List)
        .map((e) => JournalEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<JournalEntry> getEntry(String date) async {
    final data = _check(await request.get(_url('entry/$date/')));
    return JournalEntry.fromJson(data);
  }

  Future<void> saveEntry(String date, String content, String visibility) async {
    _check(
      await request.postJson(
        _url('entry/$date/'),
        jsonEncode({'content': content, 'visibility': visibility}),
      ),
    );
  }

  Future<void> deleteEntry(String date) async {
    _check(await request.post(_url('entry/$date/delete/'), {}));
  }

  Map<String, dynamic> _check(dynamic response) {
    final data = Map<String, dynamic>.from(response as Map);
    if (data['error'] != null) throw JournalError('${data['error']}');
    return data;
  }
}

class JournalError implements Exception {
  JournalError(this.message);

  final String message;

  @override
  String toString() => message;
}