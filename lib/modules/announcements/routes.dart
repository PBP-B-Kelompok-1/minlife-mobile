import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_session.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcements_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

final _api = ApiClient(client: _announcementHttpClient());
final _standaloneSession = CookieRequest();
final _publicRepository = AnnouncementsRepository(_api);

http.Client _announcementHttpClient() {
  final client = http.Client();
  if (kIsWeb) {
    (client as dynamic).withCredentials = true;
  }
  return client;
}

final announcementsRoutes = <RouteBase>[
  GoRoute(
    name: 'announcements',
    path: '/announcements',
    builder: (context, state) {
      final account = context.read<CookieRequest?>();
      final session = AnnouncementSession(account ?? _standaloneSession, _api);
      return AnnouncementsPage(
        repository: AnnouncementsRepository(
          _api,
          sessionHeaders: () => session.headers,
        ),
        session: session,
        sharedAccount: account != null,
      );
    },
    routes: [
      GoRoute(
        name: 'announcement-detail',
        path: ':id',
        builder: (context, state) => AnnouncementDetailPage(
          repository: _publicRepository,
          id: state.pathParameters['id']!,
        ),
      ),
    ],
  ),
];
