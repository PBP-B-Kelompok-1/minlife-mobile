import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_push.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/users/user_services/users_api.dart'
    show UsersApi;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final unsubscribeStatus in [200, 503]) {
    test(
      'Users logout handles unsubscribe status $unsubscribeStatus',
      () async {
        final events = <String>[];
        SharedPreferences.setMockInitialValues({
          'cookies': jsonEncode({
            'sessionid': Cookie('sessionid', 'test-session', null).toJson(),
            'csrftoken': Cookie('csrftoken', 'test-csrf', null).toJson(),
          }),
        });
        final request = _TestCookieRequest(events);
        await request.init();

        final client = ApiClient(
          client: MockClient((request) async {
            events.add('unsubscribe');
            expect(
              request.url.path,
              '/api/v1/announcements/notifications/unsubscribe/',
            );
            expect(
              request.headers['cookie'],
              contains('sessionid=test-session'),
            );
            expect(request.headers['x-csrftoken'], 'test-csrf');
            expect(jsonDecode(request.body), {'installation_id': 'test-fid'});
            return http.Response('{}', unsubscribeStatus);
          }),
        );
        addTearDown(client.close);
        AnnouncementPush.instance = _TestPush();
        addTearDown(() => AnnouncementPush.instance = null);

        final logout = UsersApi(request, client).logout(accountId: 'test-user');
        if (unsubscribeStatus == 200) {
          await logout;
          expect(events, ['unsubscribe', 'logout']);
          expect(request.loggedIn, isFalse);
          expect(request.local.containsKey('cookies'), isFalse);
        } else {
          await expectLater(logout, throwsA(isA<ApiException>()));
          expect(events, ['unsubscribe']);
          expect(request.loggedIn, isTrue);
          expect(request.local.containsKey('cookies'), isTrue);
        }
      },
    );
  }
}

class _TestCookieRequest extends CookieRequest {
  _TestCookieRequest(this.events);

  final List<String> events;

  @override
  Future<dynamic> logout(String url) async {
    expect(Uri.parse(url).path, '/api/v1/users/logout/');
    events.add('logout');
    loggedIn = false;
    return {'status': true};
  }
}

class _TestPush extends Fake implements AnnouncementPush {
  @override
  Future<void> disable(AnnouncementsRepository repository, String accountId) {
    expect(accountId, 'test-user');
    return repository.unsubscribe('test-fid');
  }
}
