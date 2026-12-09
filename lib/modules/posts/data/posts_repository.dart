import 'package:html/parser.dart' as html_parser;
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/posts/data/posts_api_service.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/models/tag.dart';

/// Converts the posts API response into app models.
class PostsRepository {
  PostsRepository(this._service, this._apiClient);

  final PostsApiService _service;
  final ApiClient _apiClient;

  Future<List<Post>> getPosts() async {
    final response = await _service.fetchPosts();
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Expected "data" to be a list of posts.');
    }

    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'Expected each post to be a JSON object.',
            );
          }
          return Post.fromJson(_withAbsoluteMediaUrls(item));
        })
        .toList(growable: false);
  }

  Future<List<Tag>> getTags() async {
    final response = await _service.fetchTags();
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Expected "data" to be a list of tags.');
    }

    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'Expected each tag to be a JSON object.',
            );
          }
          return Tag.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<Post> getPost(String postId) async {
    final response = await _service.fetchPost(postId);
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected "data" to be a post object.');
    }
    return Post.fromJson(_withAbsoluteMediaUrls(data));
  }

  Future<Post> createPost({
    required String title,
    required String content,
    required List<String> tagIds,
    List<int>? challengeImageBytes,
    String? challengeImageFilename,
  }) async => _postFromResponse(
    await _service.createPost(
      title: title,
      content: content,
      tagIds: tagIds,
      challengeImageBytes: challengeImageBytes,
      challengeImageFilename: challengeImageFilename,
    ),
  );

  Future<Post> updatePost({
    required String postId,
    required String title,
    required String content,
    required List<String> tagIds,
    List<int>? challengeImageBytes,
    String? challengeImageFilename,
  }) async => _postFromResponse(
    await _service.updatePost(
      postId: postId,
      title: title,
      content: content,
      tagIds: tagIds,
      challengeImageBytes: challengeImageBytes,
      challengeImageFilename: challengeImageFilename,
    ),
  );

  Future<void> votePost(String postId, int voteValue) =>
      _service.votePost(postId, voteValue);

  Future<void> deletePost(String postId) => _service.deletePost(postId);

  Post _postFromResponse(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected "data" to be a post object.');
    }
    return Post.fromJson(_withAbsoluteMediaUrls(data));
  }

  Map<String, dynamic> _withAbsoluteMediaUrls(Map<String, dynamic> post) {
    final normalized = Map<String, dynamic>.from(post);
    for (final key in ['avatar_url', 'challenge_image_url']) {
      final value = normalized[key];
      if (value is String && value.isNotEmpty) {
        normalized[key] = _apiClient.resolveUrl(value).toString();
      }
    }
    final content = normalized['content'];
    if (content is String && content.isNotEmpty) {
      final fragment = html_parser.parseFragment(content);
      for (final image in fragment.querySelectorAll('img[src]')) {
        final source = image.attributes['src'];
        if (source != null && source.isNotEmpty) {
          image.attributes['src'] = _apiClient.resolveUrl(source).toString();
        }
      }
      normalized['content'] = fragment.outerHtml;
    }
    return normalized;
  }
}
