import 'package:minlife_mobile/app/api/api_client.dart';

/// HTTP endpoints for comments belonging to posts.
class CommentsApiService {
  CommentsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchComments(String postId) =>
      _apiClient.getJson('/api/v1/posts/$postId/comments');

  Future<Map<String, dynamic>> createComment({
    required String postId,
    required String content,
    String? replyToCommentId,
  }) => _apiClient.postJson(
    '/api/v1/posts/$postId/comments/create',
    body: {'content': content, 'replies_to_comment': ?replyToCommentId},
  );

  Future<Map<String, dynamic>> voteComment({
    required String commentId,
    required int voteValue,
  }) {
    if (voteValue != 1 && voteValue != -1) {
      throw ArgumentError.value(voteValue, 'voteValue', 'Must be 1 or -1.');
    }
    return _apiClient.postJson(
      '/api/v1/posts/comments/$commentId/vote',
      body: {'vote_value': voteValue},
    );
  }

  Future<void> deleteComment({
    required String postId,
    required String commentId,
  }) async {
    await _apiClient.postJson(
      '/api/v1/posts/comments/$commentId/delete',
    );
  }
}
