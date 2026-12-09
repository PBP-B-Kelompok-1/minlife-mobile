import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/current_challenge_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/current_challenge_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

void main() {
  late ApiClient apiClient;

  setUp(() {
    apiClient = ApiClient(baseUri: Uri.parse('https://example.test'));
  });

  tearDown(() {
    apiClient.close();
  });

  testWidgets('shows loading until the current challenge is loaded', (
    tester,
  ) async {
    final response = Completer<Map<String, dynamic>?>();
    final service = FakeChallengeApiService()
      ..onFetchCurrentChallenge = () => response.future;
    final provider = CurrentChallengeProvider(service);
    addTearDown(provider.dispose);
    final load = provider.load();

    await tester.pumpWidget(_testApp(provider, apiClient));
    expect(find.text(ChallengeStrings.loading), findsOneWidget);

    response.complete(_challengeResponse());
    await load;
    await tester.pumpAndSettle();

    expect(find.text('Current challenge'), findsOneWidget);
  });

  testWidgets('shows an error and retry reloads successfully', (tester) async {
    var requests = 0;
    final service = FakeChallengeApiService()
      ..onFetchCurrentChallenge = () async {
        requests++;
        if (requests == 1) {
          throw const ChallengeApiException(
            message: 'Localized current challenge error',
          );
        }
        return _challengeResponse();
      };
    final provider = CurrentChallengeProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(find.text('Localized current challenge error'), findsOneWidget);
    expect(find.text(ChallengeStrings.retry), findsOneWidget);

    await tester.tap(find.text(ChallengeStrings.retry));
    await tester.pumpAndSettle();

    expect(find.text('Current challenge'), findsOneWidget);
    expect(requests, 2);
  });

  testWidgets('shows the friendly empty state when no challenge is active', (
    tester,
  ) async {
    final service = FakeChallengeApiService()
      ..currentResponse = null
      ..capabilitiesError = const ChallengeApiException(
        message: 'Capabilities unavailable',
      );
    final provider = CurrentChallengeProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(provider.status, ChallengeProviderStatus.success);
    expect(find.text(ChallengeStrings.noActiveChallenge), findsOneWidget);
    expect(find.text(ChallengeStrings.noActiveChallengeBody), findsOneWidget);
    expect(find.text(ChallengeStrings.exploreAllChallenges), findsOneWidget);
    expect(service.submissionRequests, 0);
  });

  testWidgets('renders challenge content and a three-submission preview', (
    tester,
  ) async {
    final service = FakeChallengeApiService()
      ..currentResponse = _challengeResponse()
      ..submissionsResponse = _submissionsResponse();
    final provider = CurrentChallengeProvider(service);
    final session = SessionUser()
      ..setUser(id: 'user-id', username: 'nara', isModerator: false);
    addTearDown(provider.dispose);
    addTearDown(session.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient, session: session));

    expect(find.text('Current challenge'), findsOneWidget);
    expect(find.text(ChallengeStrings.challengeNumber(7)), findsOneWidget);
    expect(find.text(ChallengeStrings.statusOpen), findsOneWidget);
    expect(find.text(ChallengeStrings.timelineLabel), findsOneWidget);
    expect(find.text('Hari 1: Task 1'), findsWidgets);
    expect(find.text(ChallengeStrings.lockedTask), findsNothing);
    expect(find.textContaining('Hari 7:'), findsNothing);
    expect(find.text(ChallengeStrings.goalTitle), findsOneWidget);
    expect(find.text(ChallengeStrings.badgeTitle), findsOneWidget);
    expect(find.text(ChallengeStrings.submissionsShared(12)), findsOneWidget);
    expect(find.text(ChallengeStrings.shareProgress), findsOneWidget);
    expect(provider.submissions, hasLength(3));
    expect(service.submissionSort, 'score');
    expect(service.submissionPageSize, 3);
  });

  testWidgets('refresh reloads the current challenge', (tester) async {
    final service = FakeChallengeApiService();
    final provider = CurrentChallengeProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    service.currentResponse = _challengeResponse(longTitle: true);

    await provider.refresh();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(service.currentRequests, 2);
    expect(
      find.textContaining('A very long weekly challenge title'),
      findsOneWidget,
    );
  });

  testWidgets('shows the login action to a guest instead of sharing', (
    tester,
  ) async {
    final provider = CurrentChallengeProvider(FakeChallengeApiService());
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(find.text(ChallengeStrings.loginToJoin), findsOneWidget);
    expect(find.text(ChallengeStrings.shareProgress), findsNothing);
  });

  testWidgets('shows the already-submitted action disabled', (tester) async {
    final service = FakeChallengeApiService()
      ..currentResponse = _challengeResponse(hasSubmitted: true);
    final provider = CurrentChallengeProvider(service);
    final session = SessionUser()
      ..setUser(id: 'user-id', username: 'nara', isModerator: false);
    addTearDown(provider.dispose);
    addTearDown(session.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient, session: session));

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, ChallengeStrings.alreadySubmitted),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('does not overflow at a narrow width', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = FakeChallengeApiService()
      ..currentResponse = _challengeResponse(longTitle: true)
      ..submissionsResponse = _submissionsResponse();
    final provider = CurrentChallengeProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

Widget _testApp(
  CurrentChallengeProvider provider,
  ApiClient apiClient, {
  SessionUser? session,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CurrentChallengeProvider>.value(value: provider),
    if (session == null)
      ChangeNotifierProvider<SessionUser>(create: (_) => SessionUser())
    else
      ChangeNotifierProvider<SessionUser>.value(value: session),
    Provider<ApiClient>.value(value: apiClient),
    Provider<CookieRequest>(create: (_) => CookieRequest()),
  ],
  child: const MaterialApp(home: CurrentChallengePage()),
);

Map<String, dynamic> _challengeResponse({
  bool longTitle = false,
  bool hasSubmitted = false,
}) => {
  'id': 7,
  'title': longTitle
      ? 'A very long weekly challenge title that must wrap on narrow screens'
      : 'Current challenge',
  'week_start': '2026-11-16',
  'week_end': '2026-11-22',
  'status': 'open',
  'upvote_threshold': 5,
  'submission_count': 12,
  'badge': {
    'id': 1,
    'name': 'Weekly badge',
    'description': 'Badge description',
    'icon_url': '',
  },
  'goal': 'Build a healthy daily habit.',
  'current_day': 1,
  'has_submitted': hasSubmitted,
  'tasks': [
    {
      'id': 1,
      'day_number': 1,
      'date': '2026-11-16',
      'title': 'Task 1',
      'description':
          'A longer task description that wraps instead of overflowing.',
    },
  ],
};

Map<String, dynamic> _submissionsResponse() => {
  'count': 4,
  'next': 'https://example.test/challenges/7/submissions/?page=2',
  'previous': null,
  'results': List.generate(
    4,
    (index) => {
      'id': index + 1,
      'score': 10 - index,
      'created_at': '2026-11-17T09:30:00+07:00',
      'user': {'id': 'user-$index', 'username': 'member$index'},
      'post': {
        'id': 'post-$index',
        'title': 'Submission $index',
        'image_url': null,
      },
    },
  ),
};

class FakeChallengeApiService extends Fake implements ChallengeApiService {
  Map<String, dynamic>? currentResponse = _challengeResponse();
  Map<String, dynamic> submissionsResponse = _submissionsResponse();
  Map<String, dynamic> capabilitiesResponse = {
    'can_create': false,
    'can_change': false,
    'can_delete': false,
  };
  Object? capabilitiesError;
  Future<Map<String, dynamic>?> Function()? onFetchCurrentChallenge;
  String? submissionSort;
  int? submissionPageSize;
  int currentRequests = 0;
  int submissionRequests = 0;

  @override
  Future<Map<String, dynamic>?> fetchCurrentChallenge() async {
    currentRequests++;
    final handler = onFetchCurrentChallenge;
    if (handler != null) return handler();
    return currentResponse;
  }

  @override
  Future<Map<String, dynamic>> fetchSubmissions(
    int challengeId, {
    String sort = 'score',
    int? page,
    int? pageSize,
  }) async {
    submissionRequests++;
    submissionSort = sort;
    submissionPageSize = pageSize;
    return submissionsResponse;
  }

  @override
  Future<Map<String, dynamic>> fetchCapabilities() async {
    if (capabilitiesError case final error?) throw error;
    return capabilitiesResponse;
  }
}
