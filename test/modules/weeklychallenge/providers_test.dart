import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_detail_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_list_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';

typedef ListResponseHandler = Future<Map<String, dynamic>> Function(
  String status,
  String? query,
  int? page,
  int? pageSize,
);

void main() {
  group('ChallengeListProvider', () {
    test('loads challenges and capabilities successfully', () async {
      final service = FakeChallengeApiService()
        ..listResponse = _challengePage([_challengeJson()]);
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);

      final capabilitiesResponse = Completer<Map<String, dynamic>>();
      service.onFetchCapabilities = () => capabilitiesResponse.future;
      final load = provider.load();

      expect(provider.capabilitiesStatus, ChallengeProviderStatus.loading);
      capabilitiesResponse.complete({
        'can_create': true,
        'can_change': false,
        'can_delete': false,
      });
      await load;

      expect(provider.status, ChallengeProviderStatus.success);
      expect(provider.items.single.title, 'First challenge');
      expect(provider.capabilitiesStatus, ChallengeProviderStatus.success);
      expect(provider.capabilities?.canCreate, isTrue);
      expect(service.listRequests.single.status, 'all');
    });

    test('refresh reloads the list and capabilities', () async {
      final service = FakeChallengeApiService()
        ..listResponse = _challengePage([
          _challengeJson(title: 'Before refresh'),
        ]);
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);

      await provider.load();
      service.listResponse = _challengePage([
        _challengeJson(title: 'After refresh'),
      ]);
      await provider.refresh();

      expect(service.listRequests, hasLength(2));
      expect(service.capabilitiesRequests, 2);
      expect(provider.items.single.title, 'After refresh');
    });

    test(
      'exposes an API error without discarding its localized message',
      () async {
        final service = FakeChallengeApiService()
          ..listError = const ChallengeApiException(
            message: 'Localized list error',
          );
        final provider = ChallengeListProvider(service);
        addTearDown(provider.dispose);

        await provider.load();

        expect(provider.status, ChallengeProviderStatus.error);
        expect(provider.errorMessage, 'Localized list error');
      },
    );

    test('treats an empty page as a successful empty result', () async {
      final service = FakeChallengeApiService()
        ..listResponse = _challengePage([]);
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);

      await provider.load();

      expect(provider.status, ChallengeProviderStatus.success);
      expect(provider.items, isEmpty);
      expect(provider.hasMore, isFalse);
    });

    test('changes the status filter and fetches its results', () async {
      final service = FakeChallengeApiService()
        ..listResponse = _challengePage([_challengeJson(status: 'past')]);
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);
      await provider.load();

      await provider.setStatusFilter(ChallengeListFilter.past);

      expect(provider.statusFilter, ChallengeListFilter.past);
      expect(service.listRequests.last.status, 'past');
      expect(provider.items.single.status, 'past');
    });

    testWidgets('debounces search changes for 400 milliseconds', (
      tester,
    ) async {
      final service = FakeChallengeApiService()
        ..listResponse = _challengePage([]);
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);

      provider.setSearchQuery('older query');
      await tester.pump(const Duration(milliseconds: 300));
      provider.setSearchQuery('latest query');
      await tester.pump(const Duration(milliseconds: 399));
      expect(service.listRequests, isEmpty);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      expect(service.listRequests, hasLength(1));
      expect(service.listRequests.single.query, 'latest query');
    });

    test('appends pages and updates hasMore', () async {
      final service = FakeChallengeApiService()
        ..onFetchChallenges = (status, query, page, pageSize) async {
          if (page == 1) {
            return _challengePage([
              _challengeJson(id: 1, title: 'First challenge'),
            ], next: 'https://example.test/challenges/?page=2');
          }
          return _challengePage([
            _challengeJson(id: 2, title: 'Second challenge'),
          ]);
        };
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);

      await provider.load();
      expect(provider.hasMore, isTrue);

      await provider.loadMore();

      expect(service.listRequests.map((request) => request.page), [1, 2]);
      expect(provider.items.map((challenge) => challenge.title), [
        'First challenge',
        'Second challenge',
      ]);
      expect(provider.hasMore, isFalse);
      expect(provider.isLoadingMore, isFalse);
    });

    test('ignores a stale response after changing filters', () async {
      final staleResponse = Completer<Map<String, dynamic>>();
      final service = FakeChallengeApiService()
        ..onFetchChallenges = (status, query, page, pageSize) {
          if (status == 'all') return staleResponse.future;
          return Future.value(
            _challengePage([
              _challengeJson(id: 2, title: 'Open challenge', status: 'open'),
            ]),
          );
        };
      final provider = ChallengeListProvider(service);
      addTearDown(provider.dispose);

      final firstLoad = provider.load();
      await provider.setStatusFilter(ChallengeListFilter.open);
      staleResponse.complete(
        _challengePage([
          _challengeJson(id: 1, title: 'Stale challenge', status: 'past'),
        ]),
      );
      await firstLoad;

      expect(provider.statusFilter, ChallengeListFilter.open);
      expect(provider.items.single.title, 'Open challenge');
    });
  });

  group('ChallengeDetailProvider', () {
    test(
      'loads detail, submissions, and capabilities; sort reloads entries',
      () async {
        final service = FakeChallengeApiService();
        final provider = ChallengeDetailProvider(
          service: service,
          challengeId: 7,
        );
        addTearDown(provider.dispose);

        await provider.load();

        expect(provider.status, ChallengeProviderStatus.success);
        expect(provider.challenge?.id, 7);
        expect(provider.submissionsStatus, ChallengeProviderStatus.success);
        expect(provider.submissions.single.post.title, 'First submission');
        expect(provider.capabilitiesStatus, ChallengeProviderStatus.success);
        expect(service.submissionSorts, ['score']);
        expect(service.challengeRequests, 1);

        await provider.toggleSort();

        expect(provider.sort, ChallengeSubmissionSort.newest);
        expect(service.submissionSorts, ['score', 'newest']);

        await provider.refresh();
        expect(service.challengeRequests, 2);
        expect(service.submissionSorts, ['score', 'newest', 'newest']);
      },
    );

    test(
      'appends submission pages and resets paging when sort changes',
      () async {
        final service = FakeChallengeApiService()
          ..onFetchSubmissions = (challengeId, sort, page) async {
            if (page == 1) {
              return _submissionsPage(
                title: 'First submission',
                next: 'https://example.test/submissions/?page=2',
              );
            }
            return _submissionsPage(title: 'Second submission');
          };
        final provider = ChallengeDetailProvider(
          service: service,
          challengeId: 7,
        );
        addTearDown(provider.dispose);

        await provider.load();
        expect(provider.hasMoreSubmissions, isTrue);
        await provider.loadMoreSubmissions();

        expect(provider.submissions, hasLength(2));
        expect(
          provider.submissions.map((submission) => submission.post.title),
          ['First submission', 'Second submission'],
        );
        expect(provider.hasMoreSubmissions, isFalse);
        expect(service.submissionRequests.map((item) => item.page), [1, 2]);

        await provider.setSort(ChallengeSubmissionSort.newest);
        expect(service.submissionRequests.last.page, 1);
        expect(service.submissionRequests.last.sort, 'newest');
        expect(provider.submissions, hasLength(1));
      },
    );

    test('reports detail loading errors', () async {
      final service = FakeChallengeApiService()
        ..challengeError = const ChallengeApiException(
          message: 'Localized detail error',
        );
      final provider = ChallengeDetailProvider(
        service: service,
        challengeId: 7,
      );
      addTearDown(provider.dispose);

      await provider.load();

      expect(provider.status, ChallengeProviderStatus.error);
      expect(provider.errorMessage, 'Localized detail error');
    });

    test('exposes delete success and failure independently', () async {
      final successService = FakeChallengeApiService();
      final successProvider = ChallengeDetailProvider(
        service: successService,
        challengeId: 7,
      );
      addTearDown(successProvider.dispose);

      await successProvider.deleteChallenge();

      expect(successService.deleted, isTrue);
      expect(successProvider.deleteStatus, ChallengeProviderStatus.success);
      expect(successProvider.deleteErrorMessage, isNull);

      final failedService = FakeChallengeApiService()
        ..deleteError = const ChallengeApiException(
          message: 'Localized delete error',
        );
      final failedProvider = ChallengeDetailProvider(
        service: failedService,
        challengeId: 7,
      );
      addTearDown(failedProvider.dispose);

      await failedProvider.deleteChallenge();

      expect(failedProvider.deleteStatus, ChallengeProviderStatus.error);
      expect(failedProvider.deleteErrorMessage, 'Localized delete error');
    });
  });
}

class FakeChallengeApiService extends Fake implements ChallengeApiService {
  final List<({String status, String? query, int? page, int? pageSize})>
  listRequests = [];
  final List<String> submissionSorts = [];
  final List<({String sort, int? page})> submissionRequests = [];
  int capabilitiesRequests = 0;
  int challengeRequests = 0;

  Map<String, dynamic> listResponse = _challengePage([]);
  Map<String, dynamic> challengeResponse = _challengeJson();
  Map<String, dynamic> submissionsResponse = _submissionsPage();
  Map<String, dynamic> capabilitiesResponse = {
    'can_create': true,
    'can_change': true,
    'can_delete': true,
  };
  Object? listError;
  Object? challengeError;
  Object? deleteError;
  bool deleted = false;
  ListResponseHandler? onFetchChallenges;
  Future<Map<String, dynamic>> Function()? onFetchCapabilities;
  Future<Map<String, dynamic>> Function(int, String, int?)? onFetchSubmissions;

  @override
  Future<Map<String, dynamic>> fetchChallenges({
    String status = 'open',
    String? query,
    int? page,
    int? pageSize,
  }) async {
    listRequests.add((
      status: status,
      query: query,
      page: page,
      pageSize: pageSize,
    ));
    if (listError case final error?) throw error;
    final handler = onFetchChallenges;
    if (handler != null) return handler(status, query, page, pageSize);
    return listResponse;
  }

  @override
  Future<Map<String, dynamic>> fetchChallenge(int challengeId) async {
    challengeRequests++;
    if (challengeError case final error?) throw error;
    return {...challengeResponse, 'id': challengeId};
  }

  @override
  Future<Map<String, dynamic>> fetchSubmissions(
    int challengeId, {
    String sort = 'score',
    int? page,
    int? pageSize,
  }) async {
    submissionSorts.add(sort);
    submissionRequests.add((sort: sort, page: page));
    final handler = onFetchSubmissions;
    if (handler != null) return handler(challengeId, sort, page);
    return submissionsResponse;
  }

  @override
  Future<Map<String, dynamic>> fetchCapabilities() async {
    capabilitiesRequests++;
    final handler = onFetchCapabilities;
    if (handler != null) return handler();
    return capabilitiesResponse;
  }

  @override
  Future<Map<String, dynamic>?> fetchCurrentChallenge() async => null;

  @override
  Future<void> deleteChallenge(int challengeId) async {
    if (deleteError case final error?) throw error;
    deleted = true;
  }
}

Map<String, dynamic> _challengePage(
  List<Map<String, dynamic>> results, {
  String? next,
}) => {
  'count': results.length,
  'next': next,
  'previous': null,
  'results': results,
};

Map<String, dynamic> _challengeJson({
  int id = 1,
  String title = 'First challenge',
  String status = 'open',
}) => {'id': id, 'title': title, 'week_start': '2026-11-16', 'status': status};

Map<String, dynamic> _submissionsPage({
  String title = 'First submission',
  String? next,
}) => {
  'count': 1,
  'next': next,
  'previous': null,
  'results': [
    {
      'id': 1,
      'score': 5,
      'created_at': '2026-11-17T09:30:00+07:00',
      'user': {'id': 'user-id', 'username': 'nara'},
      'post': {'id': 'post-id', 'title': title, 'image_url': null},
    },
  ],
};
