// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:minlife_mobile/main.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';

void main() {
  testWidgets('renders the community feed', (WidgetTester tester) async {
    await tester.pumpWidget(const MinlifeApp());

    expect(find.text('LATEST ANNOUNCEMENTS'), findsOneWidget);
    expect(find.text('Lorem'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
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
