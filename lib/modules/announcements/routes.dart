import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_session.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcements_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

final _api = ApiClient();
final _standaloneSession = CookieRequest();
final _publicRepository = AnnouncementsRepository(_api);

final announcementsRoutes = <RouteBase>[
  GoRoute(
    name: 'announcements',
    path: '/announcements',
    builder: (context, state) {
      if (kIsWeb) return AnnouncementsPage(repository: _publicRepository);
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
