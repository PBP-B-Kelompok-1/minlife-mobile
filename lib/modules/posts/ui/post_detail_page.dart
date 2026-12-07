import 'package:flutter/material.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/comment_thread.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';

class PostDetailPage extends StatelessWidget {
  const PostDetailPage({super.key, required this.postId});

  final String postId;

  static final _post = Post(
    id: '7410c0cf-c8d9-47b8-aabc-1d9a6d6cfa10',
    userId: '21a2c2bd-92d6-4326-ae2c-989e54cc7d8a',
    username: 'nara',
    avatarUrl: null,
    title: 'Finding room to breathe',
    content: 'I cleared one small shelf today. It is surprising how much calmer a room can feel when there is space for the things I use every day. I want to keep that feeling in the rest of my home, one small corner at a time.',
    tags: const [
      PostTag(id: '41835bd8-7cb3-42f8-afdf-12fa55f8830f', title: 'minimalism'),
      PostTag(id: '84b1f7a2-5581-4c1d-9b32-2f0d47984142', title: 'home'),
    ],
    voteCount: 24,
    userVoteValue: 0,
    commentCount: 6,
    challengeImageUrl: null,
    createdAt: DateTime.utc(2026, 12, 4),
    updatedAt: null,
    canUpdate: false,
    canDelete: false,
  );

  static const _comments = <PostComment>[
    PostComment(
      author: 'dimas',
      content: 'This is such a good reminder. Small spaces are a lovely place to start.',
      voteCount: 8,
      replies: [
        PostComment(
          author: 'nara',
          content:
              'Exactly! It made the next step feel much less overwhelming.',
          voteCount: 3,
        ),
      ],
    ),
    PostComment(
      author: 'salsa',
      content: 'I did the same with my desk last weekend. It has made working from home feel much calmer.',
      voteCount: 5,
    ),
  ];

  @override
  Widget build(BuildContext context) => BasePage(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            PostCard(post: _post),
            const SizedBox(height: 28),
            Text('Comments', style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 16),
            const CommentComposer(),
            const SizedBox(height: 20),
            for (final comment in _comments) ...[
              CommentCard(comment: comment),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    ),
  );
}
