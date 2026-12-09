import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_form_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/challenge_form_page.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows create fields and lets the moderator add a task', (
    tester,
  ) async {
    final provider = ChallengeFormProvider(service: FakeChallengeApiService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(_testApp(provider));
    expect(find.text(ChallengeStrings.createTitle), findsOneWidget);
    expect(find.text(ChallengeStrings.fieldTitle), findsOneWidget);
    expect(find.text(ChallengeStrings.tasksSection), findsOneWidget);
    expect(find.text(ChallengeStrings.taskLabel(1)), findsNothing);

    await tester.ensureVisible(find.text(ChallengeStrings.addTask));
    await tester.tap(find.text(ChallengeStrings.addTask));
    await tester.pumpAndSettle();
    expect(find.text(ChallengeStrings.taskLabel(1)), findsOneWidget);
  });

  testWidgets('shows loading and then loaded edit values', (tester) async {
    final response = Completer<Map<String, dynamic>>();
    final provider = ChallengeFormProvider(
      service: FakeChallengeApiService()
        ..challengeResponseFuture = response.future,
      challengeId: 7,
    );
    addTearDown(provider.dispose);
    final load = provider.load();

    await tester.pumpWidget(_testApp(provider));
    expect(find.text(ChallengeStrings.loading), findsOneWidget);

    response.complete(_challengeJson());
    await load;
    await tester.pumpAndSettle();
    expect(find.text(ChallengeStrings.editTitle), findsOneWidget);
    expect(find.text('Existing challenge'), findsOneWidget);
    expect(find.text('Existing task'), findsOneWidget);
  });

  testWidgets('shows an edit-load error and retries', (tester) async {
    var requests = 0;
    final service = FakeChallengeApiService()
      ..onFetchChallenge = () async {
        requests++;
        if (requests == 1) {
          throw const ChallengeApiException(
            message: 'Localized edit load error',
          );
        }
        return _challengeJson();
      };
    final provider = ChallengeFormProvider(service: service, challengeId: 7);
    addTearDown(provider.dispose);
    await provider.load();
    await tester.pumpWidget(_testApp(provider));

    expect(find.text('Localized edit load error'), findsOneWidget);
    await tester.tap(find.text(ChallengeStrings.retry));
    await tester.pumpAndSettle();

    expect(find.text('Existing challenge'), findsOneWidget);
    expect(requests, 2);
  });

  testWidgets('does not overflow on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChallengeFormProvider(service: FakeChallengeApiService());
    addTearDown(provider.dispose);
    provider.addTask();
    await tester.pumpWidget(_testApp(provider));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('disables submit while a save is in progress', (tester) async {
    final service = FakeChallengeApiService()
      ..createCompleter = Completer<void>();
    final provider = ChallengeFormProvider(service: service);
    addTearDown(provider.dispose);
    provider.updateField('title', 'Challenge');
    provider.updateField('background', 'Context');
    provider.updateField('description', 'Instructions');
    provider.updateField('goal', 'Goal');
    provider.updateField('upvote_threshold', '1');
    provider.updateField('week_start', '2027-03-19');

    await tester.pumpWidget(_testApp(provider));
    final button = find.widgetWithText(
      FilledButton,
      ChallengeStrings.saveChallenge,
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });
}

Widget _testApp(ChallengeFormProvider provider) => ChangeNotifierProvider.value(
  value: provider,
  child: const MaterialApp(home: ChallengeFormPage()),
);

Map<String, dynamic> _challengeJson() => {
  'id': 7,
  'title': 'Existing challenge',
  'week_start': '2027-03-19',
  'week_end': '2027-03-25',
  'status': 'upcoming',
  'upvote_threshold': 10,
  'submission_count': 0,
  'badge': null,
  'background': 'Existing context',
  'description': 'Existing instructions',
  'goal': 'Existing goal',
  'tasks': [
    {
      'id': 2,
      'day_number': 1,
      'date': '2027-03-19',
      'title': 'Existing task',
      'description': 'Task details',
    },
  ],
};

class FakeChallengeApiService extends Fake implements ChallengeApiService {
  Map<String, dynamic> Function() unused = () => _challengeJson();
  Future<Map<String, dynamic>>? challengeResponseFuture;
  Future<Map<String, dynamic>> Function()? onFetchChallenge;
  Completer<void>? createCompleter;

  @override
  Future<Map<String, dynamic>> fetchChallenge(int challengeId) async {
    final handler = onFetchChallenge;
    if (handler != null) return handler();
    final response = challengeResponseFuture;
    if (response != null) return response;
    return _challengeJson();
  }

  @override
  Future<Map<String, dynamic>> createChallenge(
    Map<String, dynamic> body,
  ) async {
    await createCompleter?.future;
    return {'id': 8, ...body};
  }
}
