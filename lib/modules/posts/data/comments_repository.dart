import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/posts/data/comments_api_service.dart';
import 'package:minlife_mobile/modules/posts/models/comment.dart';

/// Converts comments API responses into app models.
class CommentsRepository {
  CommentsRepository(this._service, this._apiClient);

  final CommentsApiService _service;
  final ApiClient _apiClient;

  Future<List<Comment>> getComments(String postId) async {
    final response = await _service.fetchComments(postId);
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Expected "data" to be a list of comments.');
    }

    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'Expected each comment to be a JSON object.',
            );
          }
          return Comment.fromJson(_withAbsoluteAvatarUrls(item));
        })
        .toList(growable: false);
  }

  Future<String> createComment({
    required String postId,
    required String content,
    String? replyToCommentId,
  }) async {
    final response = await _service.createComment(
      postId: postId,
      content: content,
      replyToCommentId: replyToCommentId,
    );
    final commentId = response['comment_id'];
    if (commentId is! String || commentId.isEmpty) {
      throw const FormatException('Expected "comment_id" in comment response.');
    }
    return commentId;
  }

  Future<void> voteComment({
    required String commentId,
    required int voteValue,
  }) async {
    await _service.voteComment(commentId: commentId, voteValue: voteValue);
  }

  Future<void> deleteComment({
    required String postId,
    required String commentId,
  }) => _service.deleteComment(postId: postId, commentId: commentId);

  Map<String, dynamic> _withAbsoluteAvatarUrls(Map<String, dynamic> comment) {
    final normalized = Map<String, dynamic>.from(comment);
    final avatarUrl = normalized['avatar_url'];
    if (avatarUrl is String && avatarUrl.isNotEmpty) {
      normalized['avatar_url'] = _apiClient.resolveUrl(avatarUrl).toString();
    }

    final replies = normalized['replies'];
    if (replies is List) {
      normalized['replies'] = replies
          .map((reply) {
            if (reply is! Map<String, dynamic>) {
              throw const FormatException(
                'Expected each reply to be a JSON object.',
              );
            }
            return _withAbsoluteAvatarUrls(reply);
          })
          .toList(growable: false);
    }
    return normalized;
  }
}
