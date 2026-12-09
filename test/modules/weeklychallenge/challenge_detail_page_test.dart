import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_detail_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/challenge_detail_page.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows revealed tasks and leaderboard controls only', (
    tester,
  ) async {
    final provider = ChallengeDetailProvider(
      service: FakeChallengeApiService(),
      challengeId: 7,
    );
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider));

    expect(find.text('Open challenge'), findsOneWidget);
    expect(find.text('Hari 1: First task'), findsOneWidget);
    expect(find.text('Hari 2: Second task'), findsOneWidget);
    expect(find.text(ChallengeStrings.nextTasksOpenDaily), findsOneWidget);
    expect(find.text(ChallengeStrings.lockedTask), findsNothing);
    expect(find.text(ChallengeStrings.scoreExplanation), findsOneWidget);
    expect(find.text(ChallengeStrings.sortNewest), findsOneWidget);
  });

  testWidgets('treats teaser detail as not found', (tester) async {
    final provider = ChallengeDetailProvider(
      service: FakeChallengeApiService()..teaser = true,
      challengeId: 7,
    );
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider));

    expect(find.text(ChallengeStrings.errorNotFound), findsOneWidget);
    expect(find.text(ChallengeStrings.lockedTask), findsNothing);
  });

  testWidgets('shows moderator actions only when capabilities allow them', (
    tester,
  ) async {
    final provider = ChallengeDetailProvider(
      service: FakeChallengeApiService()
        ..capabilitiesResponse = {
          'can_create': false,
          'can_change': false,
          'can_delete': false,
        },
      challengeId: 7,
    );
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider));

    expect(find.byTooltip(ChallengeStrings.edit), findsNothing);
    expect(find.byTooltip(ChallengeStrings.delete), findsNothing);
  });

  testWidgets('shows the no-tasks state for an empty task list', (
    tester,
  ) async {
    final provider = ChallengeDetailProvider(
      service: FakeChallengeApiService()..tasks = const [],
      challengeId: 7,
    );
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider));

    expect(find.text(ChallengeStrings.noTasks), findsOneWidget);
  });

  testWidgets('does not overflow at a narrow width', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChallengeDetailProvider(
      service: FakeChallengeApiService(),
      challengeId: 7,
    );
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

Widget _testApp(ChallengeDetailProvider provider) => MultiProvider(
  providers: [
    ChangeNotifierProvider.value(value: provider),
    Provider<ApiClient>.value(value: ApiClient()),
  ],
  child: const MaterialApp(home: ChallengeDetailPage()),
);

class FakeChallengeApiService extends Fake implements ChallengeApiService {
  bool teaser = false;
  List<Map<String, dynamic>> tasks = [
    _task(1, 'First task'),
    _task(2, 'Second task'),
  ];
  Map<String, dynamic> capabilitiesResponse = {
    'can_create': true,
    'can_change': true,
    'can_delete': true,
  };

  @override
  Future<Map<String, dynamic>> fetchChallenge(int challengeId) async => {
    ..._challengeJson(tasks: tasks, teaser: teaser),
    'id': challengeId,
  };

  @override
  Future<Map<String, dynamic>> fetchCapabilities() async =>
      capabilitiesResponse;

  @override
  Future<Map<String, dynamic>> fetchSubmissions(
    int challengeId, {
    String sort = 'score',
    int? page,
    int? pageSize,
  }) async => {
    'count': 0,
    'next': null,
    'previous': null,
    'results': <dynamic>[],
  };

  @override
  Future<void> deleteChallenge(int challengeId) async {}
}

Map<String, dynamic> _challengeJson({
  required List<Map<String, dynamic>> tasks,
  required bool teaser,
}) => {
  'id': 7,
  'title': 'Open challenge',
  'week_start': '2026-12-08',
  'week_end': '2026-12-14',
  'status': 'open',
  'upvote_threshold': 5,
  'submission_count': 0,
  'badge': null,
  'background': 'Background details',
  'description': 'Challenge instructions',
  'goal': 'A clear goal',
  'current_day': 2,
  'has_submitted': false,
  'tasks': tasks,
  'is_teaser': teaser,
};

Map<String, dynamic> _task(int day, String title) => {
  'id': day,
  'day_number': day,
  'date': '2026-12-${(7 + day).toString().padLeft(2, '0')}',
  'title': title,
  'description': 'Task details',
};
