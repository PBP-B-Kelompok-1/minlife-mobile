import 'package:minlife_mobile/app/api/api_client.dart';

/// HTTP endpoints for comments belonging to posts.
class CommentsApiService {
  CommentsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchComments(String postId) =>
      _apiClient.getJson('/api/v1/posts/$postId/comments');
}
