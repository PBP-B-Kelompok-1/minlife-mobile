import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';
import 'package:minlife_mobile/modules/users/user_ui/user_avatar.dart';

void main() {
  testWidgets('post author avatar and name open the user profile', (
    tester,
  ) async {
    final router = _testRouter(isTappable: false);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
    expect(avatar.url, 'https://example.com/avatar.png');

    await tester.tap(find.byType(UserAvatar));
    await tester.pumpAndSettle();
    expect(find.text('User profile: user-id'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('nara'));
    await tester.pumpAndSettle();
    expect(find.text('User profile: user-id'), findsOneWidget);
  });

  testWidgets('post card tap is disabled when requested', (tester) async {
    final router = _testRouter(isTappable: false);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('A thoughtful post'));
    await tester.pumpAndSettle();

    expect(find.text('User profile: user-id'), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, '/posts/post-id');
  });
}

GoRouter _testRouter({required bool isTappable}) => GoRouter(
  initialLocation: '/posts/post-id',
  routes: [
    GoRoute(
      name: 'post-detail',
      path: '/posts/:postId',
      builder: (context, state) => Scaffold(
        body: PostCard(
          post: _post,
          isTappable: isTappable,
          onDelete: () async {},
        ),
      ),
    ),
    GoRoute(
      name: 'user-profile',
      path: '/users/:userId',
      builder: (context, state) => Scaffold(
        body: Text('User profile: ${state.pathParameters['userId']}'),
      ),
    ),
  ],
);

final _post = Post(
  id: 'post-id',
  userId: 'user-id',
  username: 'nara',
  avatarUrl: 'https://example.com/avatar.png',
  title: 'A thoughtful post',
  challengeImageUrl: null,
  content: '<p>Hello</p>',
  tags: const [],
  voteCount: 0,
  userVoteValue: 0,
  commentCount: 0,
  createdAt: DateTime.utc(2026),
  updatedAt: null,
  canUpdate: false,
  canDelete: false,
);
