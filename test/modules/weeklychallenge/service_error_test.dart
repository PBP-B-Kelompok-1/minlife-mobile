import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

void main() {
  group('ChallengeApiException.fromResponse', () {
    test('maps authentication and permission statuses to Indonesian copy', () {
      final unauthenticated = ChallengeApiException.fromResponse(
        statusCode: 401,
        body: '',
      );
      final forbidden = ChallengeApiException.fromResponse(
        statusCode: 403,
        body: '{"detail":"You do not have permission to perform this action."}',
      );

      expect(unauthenticated.message, ChallengeStrings.errorLoginRequired);
      expect(unauthenticated.statusCode, 401);
      expect(forbidden.message, ChallengeStrings.errorForbidden);
      expect(forbidden.statusCode, 403);
    });

    test('maps not found and protected-delete responses', () {
      final notFound = ChallengeApiException.fromResponse(
        statusCode: 404,
        body: '{"detail":"Not found."}',
      );
      final protectedDelete = ChallengeApiException.fromResponse(
        statusCode: 409,
        body: '{"detail":"Challenge tidak dapat dihapus karena masih digunakan."}',
      );

      expect(notFound.message, ChallengeStrings.errorNotFound);
      expect(protectedDelete.message, ChallengeStrings.deleteProtected);
    });

    test('preserves nested task validation errors from a 400 response', () {
      final exception = ChallengeApiException.fromResponse(
        statusCode: 400,
        body: jsonEncode({
          'week_start': [
            'Rentang tanggal challenge tidak boleh tumpang tindih dengan challenge lain.',
          ],
          'tasks': [
            {
              'day_number': [
                'Ensure this value is greater than or equal to 1.',
              ],
            },
          ],
        }),
      );

      expect(exception.message, ChallengeStrings.errorValidation);
      expect(exception.fieldErrors['week_start'], isA<List<dynamic>>());
      final taskErrors = exception.fieldErrors['tasks'] as List<dynamic>;
      expect((taskErrors.single as Map<String, dynamic>)['day_number'], [
        'Ensure this value is greater than or equal to 1.',
      ]);
    });

    test('uses generic Indonesian copy for malformed and unknown errors', () {
      final malformed = ChallengeApiException.fromResponse(
        statusCode: 400,
        body: '<html>bad request</html>',
      );
      final serverError = ChallengeApiException.fromResponse(
        statusCode: 500,
        body: '{"detail":"Unexpected server error"}',
      );

      expect(malformed.message, ChallengeStrings.errorValidation);
      expect(malformed.fieldErrors, isEmpty);
      expect(serverError.message, ChallengeStrings.errorGeneric);
    });
  });

  test('maps decoded current-challenge absence to its empty-state copy', () {
    final exception = ChallengeApiException.fromDetail({
      'detail': 'No active challenge.',
    });

    expect(exception.statusCode, 404);
    expect(exception.message, ChallengeStrings.noActiveChallenge);
  });

  test(
    'returns null when the current-challenge endpoint has no active item',
    () async {
      final apiClient = ApiClient(baseUri: Uri.parse('https://example.test'));
      addTearDown(apiClient.close);
      final service = ChallengeApiService(
        _NoActiveChallengeRequest(),
        apiClient,
      );

      expect(await service.fetchCurrentChallenge(), isNull);
    },
  );

  test('maps network failures to the shared connection message', () {
    final exception = ChallengeApiException.network(Exception('offline'));

    expect(exception.message, ChallengeStrings.errorNetwork);
    expect(exception.cause, isA<Exception>());
  });
}

class _NoActiveChallengeRequest extends CookieRequest {
  @override
  Future<dynamic> get(String url) async => {'detail': 'No active challenge.'};
}
