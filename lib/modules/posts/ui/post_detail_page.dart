import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/posts/data/comments_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/comments_repository.dart';
import 'package:minlife_mobile/modules/posts/data/posts_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/posts_repository.dart';
import 'package:minlife_mobile/modules/posts/models/comment.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/comment_thread.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';
import 'package:minlife_mobile/modules/users/user_ui/login_guard.dart';
import 'package:provider/provider.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late final ApiClient _apiClient;
  late final PostsRepository _postsRepository;
  late final CommentsRepository _commentsRepository;
  late Future<_PostDetail> _detailFuture;

  @override
  void initState() {
    super.initState();
    _apiClient = context.read<ApiClient>();
    _postsRepository = PostsRepository(PostsApiService(_apiClient), _apiClient);
    _commentsRepository = CommentsRepository(
      CommentsApiService(_apiClient),
      _apiClient,
    );
    _detailFuture = _loadDetail();
  }

  Future<_PostDetail> _loadDetail() async {
    final postFuture = _postsRepository.getPost(widget.postId);
    final commentsFuture = _commentsRepository.getComments(widget.postId);
    return _PostDetail(post: await postFuture, comments: await commentsFuture);
  }

  void _reload() {
    setState(() {
      _detailFuture = _loadDetail();
    });
  }

  Future<void> _addComment(String content, {String? replyToCommentId}) async {
    if (!await requireLogin(context)) return;
    await _commentsRepository.createComment(
      postId: widget.postId,
      content: content,
      replyToCommentId: replyToCommentId,
    );
    if (mounted) _reload();
  }

  Future<void> _votePost(int voteValue) async {
    await _postsRepository.votePost(widget.postId, voteValue);
  }

  Future<void> _deletePost() async {
    await _postsRepository.deletePost(widget.postId);
    if (mounted) context.pop();
  }

  Future<void> _voteComment(String commentId, int voteValue) async {
    await _commentsRepository.voteComment(
      commentId: commentId,
      voteValue: voteValue,
    );
  }

  Future<void> _deleteComment(String commentId) async {
    await _commentsRepository.deleteComment(
      postId: widget.postId,
      commentId: commentId,
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => BasePage(
    appBar: const BaseAppBar(showBackButton: true),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: FutureBuilder<_PostDetail>(
          future: _detailFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || snapshot.data == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load this post.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              );
            }

            final detail = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                PostCard(
                  post: detail.post,
                  onChanged: _reload,
                  onVote: _votePost,
                  onDelete: _deletePost,
                  isTappable: false,
                ),
                const SizedBox(height: 28),
                Text(
                  'Comments',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 16),
                CommentComposer(onSubmit: (content) => _addComment(content)),
                const SizedBox(height: 20),
                if (detail.comments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Text('No comments yet.')),
                  ),
                for (final comment in detail.comments) ...[
                  CommentCard(
                    comment: comment,
                    onReplySubmitted: (commentId, content) =>
                        _addComment(content, replyToCommentId: commentId),
                    onDelete: _deleteComment,
                    onVote: _voteComment,
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _PostDetail {
  const _PostDetail({required this.post, required this.comments});

  final Post post;
  final List<Comment> comments;
}
