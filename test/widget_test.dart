// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';

import 'package:minlife_mobile/main.dart';
import 'package:minlife_mobile/modules/posts/ui/frontpage.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('renders the community feed', (WidgetTester tester) async {
    await tester.pumpWidget(const MinlifeApp());

    expect(find.text('Create'), findsOneWidget);
  });

  testWidgets('shows the newest announcement and opens its detail', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    final api = ApiClient(
      baseUri: Uri.parse('https://example.com'),
      client: MockClient((request) async {
        queries.add(request.url.queryParameters);
        return http.Response(
          jsonEncode({
            'count': 2,
            'next': null,
            'previous': null,
            'results': [
              {
                'id': 'newest-id',
                'title': 'Newest announcement',
                'content': 'Current community update',
                'created_at': '2026-12-08T00:00:00Z',
                'created_at_display': '8 Dec 2026',
              },
              {
                'id': 'older-id',
                'title': 'Older announcement',
                'content': 'Previous community update',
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
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: LatestAnnouncement()),
        ),
        GoRoute(
          name: 'announcement-detail',
          path: '/announcements/:id',
          builder: (context, state) =>
              Scaffold(body: Text('detail ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      Provider<ApiClient>.value(
        value: api,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(queries.single['sort'], 'newest');
    expect(queries.single['page'], '1');
    expect(find.text('Newest announcement'), findsOneWidget);
    expect(find.text('Older announcement'), findsNothing);

    await tester.tap(find.text('Newest announcement'));
    await tester.pumpAndSettle();
    expect(find.text('detail newest-id'), findsOneWidget);
  });

  test('parses the Django post API response', () {
    final post = Post.fromJson({
      'id': 'post-id',
      'user_id': 'user-id',
      'username': 'nara',
      'avatar_url': null,
      'title': 'A thoughtful post',
      'challenge_image_url': 'https://example.com/challenge.jpg',
      'content': '<p>Hello</p>',
      'tags': [
        {'id': 'tag-id', 'title': 'minimalism'},
      ],
      'vote_count': 4,
      'user_vote_value': 1,
      'comment_count': 2,
      'created_at': '2026-12-04T02:30:00Z',
      'updated_at': null,
      'can_update': true,
      'can_delete': false,
    });

    expect(post.username, 'nara');
    expect(post.tags.single.title, 'minimalism');
    expect(post.createdAt, DateTime.utc(2026, 12, 4, 2, 30));
    expect(post.updatedAt, isNull);
    expect(post.canUpdate, isTrue);
  });
}
