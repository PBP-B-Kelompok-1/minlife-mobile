import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcements_page.dart';

final _repository = AnnouncementsRepository(ApiClient());

final announcementsRoutes = <RouteBase>[
  GoRoute(
    name: 'announcements',
    path: '/announcements',
    builder: (context, state) => AnnouncementsPage(repository: _repository),
    routes: [
      GoRoute(
        name: 'announcement-detail',
        path: ':id',
        builder: (context, state) => AnnouncementDetailPage(
          repository: _repository,
          id: state.pathParameters['id']!,
        ),
      ),
    ],
  ),
];
