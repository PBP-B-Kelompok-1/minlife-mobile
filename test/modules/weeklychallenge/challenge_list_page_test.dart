import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_list_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/challenge_list_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

typedef _ListResponseHandler = Future<Map<String, dynamic>> Function(
  String status,
  String? query,
  int? page,
  int? pageSize,
);

void main() {
  late ApiClient apiClient;

  setUp(() {
    apiClient = ApiClient(baseUri: Uri.parse('https://example.test'));
  });

  tearDown(() {
    apiClient.close();
  });

  testWidgets('shows loading while the first page is pending', (tester) async {
    final response = Completer<Map<String, dynamic>>();
    final service = FakeChallengeApiService()
      .._onFetchChallenges = (status, query, page, pageSize) => response.future;
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    final load = provider.load();

    await tester.pumpWidget(_testApp(provider, apiClient));
    expect(find.text(ChallengeStrings.loading), findsOneWidget);

    response.complete(_page([_challenge(title: 'Loaded challenge')]));
    await load;
    await tester.pumpAndSettle();

    expect(find.text('Loaded challenge'), findsOneWidget);
  });

  testWidgets('shows the error and retry reloads the list', (tester) async {
    var requests = 0;
    final service = FakeChallengeApiService()
      .._onFetchChallenges = (status, query, page, pageSize) async {
        requests++;
        if (requests == 1) {
          throw const ChallengeApiException(message: 'Localized list error');
        }
        return _page([_challenge(title: 'Retry result')]);
      };
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(find.text('Localized list error'), findsOneWidget);
    expect(find.text(ChallengeStrings.retry), findsOneWidget);

    await tester.tap(find.text(ChallengeStrings.retry));
    await tester.pumpAndSettle();

    expect(find.text('Retry result'), findsOneWidget);
    expect(requests, 2);
  });

  testWidgets('shows the empty-list message and hint', (tester) async {
    final service = FakeChallengeApiService()..listResponse = _page([]);
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(find.text(ChallengeStrings.emptyList), findsOneWidget);
    expect(find.text(ChallengeStrings.emptyListHint), findsOneWidget);
  });

  testWidgets('shows regular cards and locked teaser cards', (tester) async {
    final service = FakeChallengeApiService()
      ..capabilitiesResponse = {
        'can_create': true,
        'can_change': true,
        'can_delete': true,
      }
      ..listResponse = _page([
        _challenge(title: 'Open challenge'),
        _challenge(
          id: 2,
          title: 'Future teaser',
          status: 'upcoming',
          isTeaser: true,
        ),
      ]);
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(find.text('Open challenge'), findsOneWidget);
    expect(find.text('Future teaser'), findsOneWidget);
    expect(find.text(ChallengeStrings.statusOpen), findsNWidgets(2));
    expect(find.text(ChallengeStrings.statusUpcoming), findsNWidgets(2));
    expect(find.text(ChallengeStrings.submissionsCount(8)), findsOneWidget);
    expect(find.text('Badge name'), findsOneWidget);
    expect(find.text(ChallengeStrings.viewDetail), findsOneWidget);
    expect(find.text(ChallengeStrings.edit), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('hides moderator actions when capabilities disallow them', (
    tester,
  ) async {
    final service = FakeChallengeApiService()
      ..capabilitiesResponse = {
        'can_create': false,
        'can_change': false,
        'can_delete': false,
      }
      ..listResponse = _page([_challenge(title: 'Ordinary challenge')]);
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text(ChallengeStrings.edit), findsNothing);
    expect(find.text(ChallengeStrings.viewDetail), findsOneWidget);
  });

  testWidgets('create and edit routes refresh the list on success', (
    tester,
  ) async {
    final service = FakeChallengeApiService()
      ..capabilitiesResponse = {
        'can_create': true,
        'can_change': true,
        'can_delete': false,
      }
      ..listResponse = _page([_challenge(title: 'Editable challenge')]);
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    final router = _testRouter(provider, apiClient);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ChallengeStrings.savedSuccess));
    await tester.pumpAndSettle();
    expect(service.listRequests, hasLength(2));

    await tester.tap(find.text(ChallengeStrings.edit));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ChallengeStrings.savedSuccess));
    await tester.pumpAndSettle();
    expect(service.listRequests, hasLength(3));
  });

  testWidgets('filter chips and search update the provider query', (
    tester,
  ) async {
    final service = FakeChallengeApiService()..listResponse = _page([]);
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));

    await tester.tap(find.text(ChallengeStrings.statusPast));
    await tester.pumpAndSettle();
    expect(provider.statusFilter, ChallengeListFilter.past);
    expect(service.listRequests.last.status, 'past');

    await tester.enterText(find.byType(TextField), 'declutter');
    expect(provider.searchQuery, 'declutter');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(service.listRequests.last.query, 'declutter');
  });

  testWidgets('does not overflow at a narrow width', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = FakeChallengeApiService()
      ..listResponse = _page([
        _challenge(
          title: 'A very long challenge title that must wrap across a narrow screen',
        ),
      ]);
    final provider = ChallengeListProvider(service);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider, apiClient));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

Widget _testApp(ChallengeListProvider provider, ApiClient apiClient) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ChallengeListProvider>.value(value: provider),
        ChangeNotifierProvider<SessionUser>(create: (_) => SessionUser()),
        Provider<ApiClient>.value(value: apiClient),
        Provider<CookieRequest>(create: (_) => CookieRequest()),
      ],
      child: const MaterialApp(home: ChallengeListPage()),
    );

GoRouter _testRouter(ChallengeListProvider provider, ApiClient apiClient) =>
    GoRouter(
      initialLocation: '/challenge-list-test',
      routes: [
        GoRoute(
          name: 'challenge-list',
          path: '/challenge-list-test',
          builder: (context, state) => _testApp(provider, apiClient),
        ),
        GoRoute(
          name: 'challenge-create',
          path: '/challenge-create-test',
          builder: (context, state) => const _ReturnSuccessPage(),
        ),
        GoRoute(
          name: 'challenge-edit',
          path: '/challenge-edit-test/:challengeId',
          builder: (context, state) => const _ReturnSuccessPage(),
        ),
        GoRoute(
          name: 'challenge-detail',
          path: '/challenge-detail-test/:challengeId',
          builder: (context, state) => const _ReturnSuccessPage(),
        ),
      ],
    );

class _ReturnSuccessPage extends StatelessWidget {
  const _ReturnSuccessPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => context.pop(true),
        child: const Text(ChallengeStrings.savedSuccess),
      ),
    ),
  );
}

Map<String, dynamic> _page(List<Map<String, dynamic>> results) => {
  'count': results.length,
  'next': null,
  'previous': null,
  'results': results,
};

Map<String, dynamic> _challenge({
  int id = 1,
  String title = 'Challenge title',
  String status = 'open',
  bool isTeaser = false,
}) => {
  'id': id,
  'title': title,
  'week_start': '2026-11-16',
  'status': status,
  if (!isTeaser) 'week_end': '2026-11-22',
  if (!isTeaser) 'submission_count': 8,
  if (!isTeaser)
    'badge': {
      'id': 5,
      'name': 'Badge name',
      'description': 'Badge description',
      'icon_url': '',
    },
  if (isTeaser) 'is_teaser': true,
};

class FakeChallengeApiService extends Fake implements ChallengeApiService {
  final List<({String status, String? query, int? page, int? pageSize})>
  listRequests = [];

  Map<String, dynamic> listResponse = _page([]);
  Map<String, dynamic> capabilitiesResponse = {
    'can_create': false,
    'can_change': false,
    'can_delete': false,
  };
  Object? listError;
  _ListResponseHandler? _onFetchChallenges;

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
    final handler = _onFetchChallenges;
    if (handler != null) return handler(status, query, page, pageSize);
    return listResponse;
  }

  @override
  Future<Map<String, dynamic>> fetchCapabilities() async =>
      capabilitiesResponse;
}
