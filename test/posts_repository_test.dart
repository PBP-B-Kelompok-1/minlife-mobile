import 'dart:convert';

import 'package:flutter_quill/flutter_quill.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/posts/data/comments_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/comments_repository.dart';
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

  test('round-trips headings, italic text, and lists through HTML', () {
    final document = quillDocumentFromHtml(
      '<h1>A heading</h1>'
      '<p><em>Italic text</em></p>'
      '<ol><li>A list item</li></ol>',
    );

    final html = quillDocumentToHtml(document);

    expect(html, contains('<h2>A heading</h2>'));
    expect(html, contains('<em>Italic text</em>'));
    expect(html, contains('<ol><li>A list item</li></ol>'));
    expect(html, isNot(contains('<h1>')));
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
                'challenge_image_url': '/media/challenges/week-1.png',
                'content': '<p>Hello</p><img src="/media/posts/post.png">',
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
      expect(
        posts.single.challengeImageUrl,
        'https://api.example.test/media/challenges/week-1.png',
      );
      expect(
        posts.single.content,
        contains('src="https://api.example.test/media/posts/post.png"'),
      );
    },
  );

  test('loads tags from the tag catalog API', () async {
    final apiClient = ApiClient(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url, Uri.parse('https://api.example.test/api/v1/tags/'));

        return http.Response(
          jsonEncode({
            'data': [
              {'id': 'tag-id', 'title': 'minimalism'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUri: Uri.parse('https://api.example.test'),
    );
    final repository = PostsRepository(PostsApiService(apiClient), apiClient);

    final tags = await repository.getTags();

    expect(tags, hasLength(1));
    expect(tags.single.id, 'tag-id');
    expect(tags.single.title, 'minimalism');
  });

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

  test('creates and updates posts using the write API contract', () async {
    final requests = <http.Request>[];
    final apiClient = ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 200);
      }),
      baseUri: Uri.parse('https://api.example.test'),
    );
    final service = PostsApiService(apiClient);

    await service.createPost(
      title: 'A new post',
      content: '<p>Hello</p>',
      tagIds: ['tag-id'],
    );
    await service.updatePost(
      postId: 'post-id',
      title: 'An updated post',
      content: '<p>Updated</p>',
      tagIds: ['tag-id'],
    );

    expect(requests.map((request) => request.url.path), [
      '/api/v1/posts/create',
      '/api/v1/posts/post-id/update',
    ]);
    expect(jsonDecode(requests.first.body), {
      'title': 'A new post',
      'content': '<p>Hello</p>',
      'tags': ['tag-id'],
    });
    expect(requests.every((request) => request.method == 'POST'), isTrue);
  });

  test('uploads challenge images as multipart post fields', () async {
    late http.Request request;
    final service = PostsApiService(
      ApiClient(
        client: MockClient((sent) async {
          request = sent;
          return http.Response('{}', 201);
        }),
        baseUri: Uri.parse('https://api.example.test'),
      ),
    );

    await service.createPost(
      title: 'Challenge complete',
      content: '<p>Proof</p>',
      tagIds: ['first-tag', 'second-tag'],
      challengeImageBytes: [1, 2, 3],
      challengeImageFilename: 'proof.png',
    );

    expect(request.url.path, '/api/v1/posts/create');
    expect(request.headers['content-type'], startsWith('multipart/form-data'));
    expect(
      request.body,
      contains('name="challenge_image"; filename="proof.png"'),
    );
    expect(request.body, contains('name="tags"\r\n\r\nfirst-tag'));
    expect(request.body, contains('name="tags"\r\n\r\nsecond-tag'));
  });

  test('deletes posts using the deployed delete API contract', () async {
    late http.Request sentRequest;
    final apiClient = ApiClient(
      client: MockClient((request) async {
        sentRequest = request;
        return http.Response('{}', 200);
      }),
      baseUri: Uri.parse('https://api.example.test'),
    );
    final repository = PostsRepository(PostsApiService(apiClient), apiClient);

    await repository.deletePost('post-id');

    expect(sentRequest.method, 'POST');
    expect(
      sentRequest.url,
      Uri.parse('https://api.example.test/api/v1/posts/post-id/delete'),
    );
  });

  test('creates comments and replies using the write API contract', () async {
    late http.Request sentRequest;
    final apiClient = ApiClient(
      client: MockClient((request) async {
        sentRequest = request;
        return http.Response(
          '{"message":"Successfully posted comment!","comment_id":"comment-id"}',
          201,
        );
      }),
      baseUri: Uri.parse('https://api.example.test'),
    );
    final repository = CommentsRepository(
      CommentsApiService(apiClient),
      apiClient,
    );

    final commentId = await repository.createComment(
      postId: 'post-id',
      content: '<p>A reply</p>',
      replyToCommentId: 'parent-id',
    );

    expect(commentId, 'comment-id');
    expect(sentRequest.method, 'POST');
    expect(
      sentRequest.url,
      Uri.parse(
        'https://api.example.test/api/v1/posts/post-id/comments/create',
      ),
    );
    expect(jsonDecode(sentRequest.body), {
      'content': '<p>A reply</p>',
      'replies_to_comment': 'parent-id',
    });
  });

  test(
    'deletes comments using the nested comment delete API contract',
    () async {
      late http.Request sentRequest;
      final apiClient = ApiClient(
        client: MockClient((request) async {
          sentRequest = request;
          return http.Response('{}', 200);
        }),
        baseUri: Uri.parse('https://api.example.test'),
      );
      final repository = CommentsRepository(
        CommentsApiService(apiClient),
        apiClient,
      );

      await repository.deleteComment(
        postId: 'post-id',
        commentId: 'comment-id',
      );

      expect(sentRequest.method, 'POST');
      expect(
        sentRequest.url,
        Uri.parse(
          'https://api.example.test/api/v1/posts/post-id/comments/comment-id/delete',
        ),
      );
    },
  );

  test('includes default session headers on API requests', () async {
    final apiClient = ApiClient(
      client: MockClient((request) async {
        expect(request.headers['cookie'], 'sessionid=session-cookie');
        return http.Response('{}', 200);
      }),
      baseUri: Uri.parse('https://api.example.test'),
      defaultHeaders: {'cookie': 'sessionid=session-cookie'},
    );

    await apiClient.postJson('/api/v1/posts/create', body: const {});
  });
}
