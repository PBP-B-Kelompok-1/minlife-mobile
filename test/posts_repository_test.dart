import 'dart:convert';

import 'package:flutter_quill/flutter_quill.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/posts/data/posts_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/posts_repository.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_content.dart';

void main() {
  test('converts Quill document content to HTML', () {
    final document = Document()..insert(0, 'A rich post');

    final html = quillDocumentToHtml(document);

    expect(html, contains('A rich post'));
    expect(html, contains('<p>'));
  });

  test(
    'loads posts from the deployed API path and normalizes media URLs',
    () async {
      final httpClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url,
          Uri.parse('https://api.example.test/api/v1/posts/'),
        );
        expect(request.headers['accept'], 'application/json');

        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'post-id',
                'user_id': 'user-id',
                'username': 'nara',
                'avatar_url': '/media/avatars/nara.png',
                'title': 'A thoughtful post',
                'challenge_image_url': null,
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
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final apiClient = ApiClient(
        client: httpClient,
        baseUri: Uri.parse('https://api.example.test'),
      );
      final repository = PostsRepository(PostsApiService(apiClient), apiClient);

      final posts = await repository.getPosts();

      expect(posts, hasLength(1));
      expect(
        posts.single.avatarUrl,
        'https://api.example.test/media/avatars/nara.png',
      );
    },
  );

  test('exposes useful errors for non-success API responses', () async {
    final apiClient = ApiClient(
      client: MockClient(
        (_) async => http.Response('{"detail":"Not authenticated"}', 401),
      ),
      baseUri: Uri.parse('https://api.example.test'),
    );

    expect(
      apiClient.getJson('/api/v1/posts/'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having((error) => error.message, 'message', 'Not authenticated'),
      ),
    );
  });

  test('sends JSON bodies with all supported mutation verbs', () async {
    final methods = <String>[];
    final apiClient = ApiClient(
      client: MockClient((request) async {
        methods.add(request.method);
        if (request.method != 'DELETE') {
          expect(request.headers['content-type'], 'application/json');
          expect(request.body, '{"title":"Updated"}');
        }
        return http.Response('{}', 200);
      }),
      baseUri: Uri.parse('https://api.example.test'),
    );

    await apiClient.postJson('/posts', body: {'title': 'Updated'});
    await apiClient.putJson('/posts/id', body: {'title': 'Updated'});
    await apiClient.patchJson('/posts/id', body: {'title': 'Updated'});
    await apiClient.deleteJson('/posts/id');

    expect(methods, ['POST', 'PUT', 'PATCH', 'DELETE']);
  });
}
