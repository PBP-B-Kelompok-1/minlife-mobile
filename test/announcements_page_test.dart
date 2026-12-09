import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_session.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcements_page.dart';

void main() {
  testWidgets('keeps the shared app bar and page navigation visible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 760);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final queries = <Map<String, String>>[];
    final api = ApiClient(
      client: MockClient((request) async {
        final query = request.url.queryParameters;
        queries.add(query);
        final secondPage = query['page'] == '2';
        return http.Response(
          jsonEncode({
            'count': 6,
            'next': secondPage ? null : '?page=2',
            'previous': secondPage ? '?page=1' : null,
            'results': [
              for (final id in secondPage ? [6] : [1, 2, 3, 4, 5])
                {
                  'id': '$id',
                  'title': 'Announcement $id',
                  'content': 'Community update',
                  'created_at': '2026-12-07T00:00:00Z',
                  'created_at_display': '7 Dec 2026',
                },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AnnouncementsPage(repository: AnnouncementsRepository(api)),
      ),
    );
    await tester.pumpAndSettle();

    final bar = find.byType(AppBar);
    final next = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Next page',
    );
    final barBounds = tester.getRect(bar);
    final pageBounds = tester.getRect(next);
    expect(barBounds, const Rect.fromLTWH(10, 10, 400, 68));
    final shape = tester.widget<AppBar>(bar).shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(AppTheme.radius));
    expect(find.text('Page 1 of 2'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(tester.getRect(bar), barBounds);
    expect(tester.getRect(next), pageBounds);

    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(queries.last['page'], '2');
    expect(queries.last['page_size'], '5');
    expect(find.text('Announcement 6'), findsOneWidget);
    expect(find.text('Page 2 of 2'), findsOneWidget);
    expect(tester.widget<IconButton>(next).onPressed, isNull);
  });

  testWidgets('leaves sign-in to the shared menu for guests', (tester) async {
    final api = ApiClient(
      client: MockClient(
        (_) async => http.Response('{"count":0,"results":[]}', 200),
      ),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: AnnouncementsPage(
          repository: AnnouncementsRepository(api),
          session: _GuestSession(),
          sharedAccount: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Announcements'), findsWidgets);
    expect(find.text('Sign in'), findsNothing);
    expect(find.text('Add Announcement'), findsNothing);
  });

  testWidgets(
    'drops moderator actions when the route receives a guest session',
    (tester) async {
      final api = ApiClient(
        client: MockClient((request) async {
          final body = request.url.path.endsWith('/capabilities/')
              ? '{"can_create":true}'
              : '{"count":0,"results":[]}';
          return http.Response(body, 200);
        }),
      );
      addTearDown(api.close);
      final repository = AnnouncementsRepository(api);

      Future<void> showPage(AnnouncementSession session) async {
        await tester.pumpWidget(
          MaterialApp(
            home: AnnouncementsPage(
              repository: repository,
              session: session,
              sharedAccount: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await showPage(_ModeratorSession());
      expect(find.text('Add Announcement'), findsOneWidget);

      await showPage(_GuestSession());
      expect(find.text('Add Announcement'), findsNothing);
    },
  );

  testWidgets('retries loading moderator permissions after a failed request', (
    tester,
  ) async {
    var permissionRequests = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/capabilities/')) {
          permissionRequests++;
          if (permissionRequests == 1) {
            return http.Response('{"detail":"Server unavailable"}', 503);
          }
          return http.Response('{"can_create":true}', 200);
        }
        return http.Response('{"count":0,"results":[]}', 200);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AnnouncementsPage(
          repository: AnnouncementsRepository(api),
          session: _ModeratorSession(),
          sharedAccount: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server unavailable'), findsOneWidget);
    expect(find.text('Add Announcement'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(permissionRequests, 2);
    final addButton = find.widgetWithText(FilledButton, 'Add Announcement');
    expect(addButton, findsOneWidget);

    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final (screenWidth, buttonWidth) in [
      (320.0, 280.0),
      (420.0, 380.0),
      (540.0, 500.0),
      (768.0, 354.0),
      (1440.0, 354.0),
    ]) {
      tester.view.physicalSize = Size(screenWidth, 760);
      await tester.pumpAndSettle();
      expect(tester.getSize(addButton).width, buttonWidth);
    }
  });
}

class _GuestSession extends Fake implements AnnouncementSession {
  @override
  bool get loggedIn => false;

  @override
  String? get accountId => null;

  @override
  bool get canLoadCapabilities => false;

  @override
  Future<void> restore() async {}
}

class _ModeratorSession extends Fake implements AnnouncementSession {
  @override
  bool get loggedIn => true;

  @override
  String get accountId => 'moderator';

  @override
  bool get canLoadCapabilities => true;

  @override
  Future<void> restore() async {}
}
