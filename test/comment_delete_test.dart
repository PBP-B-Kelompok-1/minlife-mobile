import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/posts/models/comment.dart';
import 'package:minlife_mobile/modules/posts/widgets/comment_thread.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:minlife_mobile/modules/users/user_ui/user_avatar.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('comment composer shows the signed-in user avatar', (
    tester,
  ) async {
    final sessionUser = SessionUser()
      ..setUser(
        id: 'user-id',
        username: 'nara',
        isModerator: false,
        avatarUrl: 'https://example.com/avatar.png',
      );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: sessionUser,
        child: MaterialApp(
          localizationsDelegates:
              FlutterQuillLocalizations.localizationsDelegates,
          supportedLocales: FlutterQuillLocalizations.supportedLocales,
          home: Scaffold(body: CommentComposer(onSubmit: (_) async {})),
        ),
      ),
    );
    await tester.pump();

    final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
    expect(avatar.url, 'https://example.com/avatar.png');
    expect(avatar.username, 'nara');
  });

  testWidgets('comment menu confirms and invokes delete', (tester) async {
    String? deletedCommentId;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommentCard(
            comment: _comment,
            onReplySubmitted: (_, _) async {},
            onDelete: (commentId) async {
              deletedCommentId = commentId;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('More comment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(deletedCommentId, 'comment-id');
  });
}

const _comment = Comment(
  id: 'comment-id',
  userId: 'user-id',
  username: 'nara',
  avatarUrl: null,
  content: '<p>A comment</p>',
  isDeleted: false,
  userVoteValue: 0,
  replies: [],
  replyCount: 0,
  voteCount: 0,
  canDelete: true,
);
