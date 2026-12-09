import 'package:minlife_mobile/app/api/api_client.dart';

/// HTTP endpoints for the posts feature.
///
/// Keep this class close to the backend contract; model conversion belongs in
/// [PostsRepository].
class PostsApiService {
  PostsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchPosts() => _apiClient.getJson(
    '/api/v1/posts/',
  ); // that trailing / was probably a mistake. oh well

  Future<Map<String, dynamic>> fetchTags() =>
      _apiClient.getJson('/api/v1/posts/tags');

  Future<Map<String, dynamic>> fetchPost(String postId) =>
      _apiClient.getJson('/api/v1/posts/$postId');

  Future<Map<String, dynamic>> createPost({
    required String title,
    required String content,
    required List<String> tagIds,
    List<int>? challengeImageBytes,
    String? challengeImageFilename,
  }) => _writePost(
    '/api/v1/posts/create',
    title: title,
    content: content,
    tagIds: tagIds,
    challengeImageBytes: challengeImageBytes,
    challengeImageFilename: challengeImageFilename,
  );

  Future<Map<String, dynamic>> updatePost({
    required String postId,
    required String title,
    required String content,
    required List<String> tagIds,
    List<int>? challengeImageBytes,
    String? challengeImageFilename,
  }) => _writePost(
    '/api/v1/posts/$postId/update',
    title: title,
    content: content,
    tagIds: tagIds,
    challengeImageBytes: challengeImageBytes,
    challengeImageFilename: challengeImageFilename,
  );

  Future<Map<String, dynamic>> _writePost(
    String path, {
    required String title,
    required String content,
    required List<String> tagIds,
    List<int>? challengeImageBytes,
    String? challengeImageFilename,
  }) {
    if (challengeImageBytes == null) {
      return _apiClient.postJson(
        path,
        body: {'title': title, 'content': content, 'tags': tagIds},
      );
    }
    return _apiClient.postMultipart(
      path,
      fields: {
        'title': [title],
        'content': [content],
        'tags': tagIds,
      },
      files: [
        ApiMultipartFile(
          field: 'challenge_image',
          filename: challengeImageFilename ?? 'challenge-image.jpg',
          bytes: challengeImageBytes,
          contentType: 'image/*',
        ),
      ],
    );
  }

  /// Casts an upvote (`1`) or downvote (`-1`) for a post.
  Future<Map<String, dynamic>> votePost(String postId, int voteValue) {
    if (voteValue != 1 && voteValue != -1) {
      throw ArgumentError.value(voteValue, 'voteValue', 'Must be 1 or -1.');
    }
    return _apiClient.postJson(
      '/api/v1/posts/$postId/vote',
      body: {'vote_value': voteValue},
    );
  }

  /// Deletes a post, when the signed-in user has permission.
  ///
  /// The deployed Django endpoint uses POST for this action.
  Future<void> deletePost(String postId) async {
    await _apiClient.postJson('/api/v1/posts/$postId/delete');
  }
}
