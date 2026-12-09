import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';

void main() {
  test('subscribes and unsubscribes a Firebase installation with the Django session', () async {
    final requests = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        requests.add(request.url.path);
        expect(request.method, 'POST');
        expect(request.headers['cookie'], 'sessionid=test-session');
        expect(request.headers['x-csrftoken'], 'test-csrf');
        expect(jsonDecode(request.body), {'installation_id': 'test-fid'});
        return http.Response('{}', 200);
      }),
    );
    addTearDown(api.close);
    final repository = AnnouncementsRepository(
      api,
      sessionHeaders: () => {
        'Cookie': 'sessionid=test-session',
        'X-CSRFToken': 'test-csrf',
      },
    );

    await repository.subscribe('test-fid');
    await repository.unsubscribe('test-fid');

    expect(requests, [
      '/api/v1/announcements/notifications/subscribe/',
      '/api/v1/announcements/notifications/unsubscribe/',
    ]);
  });
}
