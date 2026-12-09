import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_form_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';

void main() {
  group('ChallengeFormProvider', () {
    test('creates a complete payload and excludes removed tasks', () async {
      final service = FakeChallengeApiService();
      final provider = ChallengeFormProvider(service: service);
      addTearDown(provider.dispose);
      _fillValidForm(provider);
      provider.addTask();
      provider.updateTask(1, dayNumber: '2', title: 'Second task');
      provider.removeTask(1);

      expect(await provider.save(), isTrue);
      expect(service.createdBody, {
        'title': 'A challenge',
        'background': 'Context',
        'description': 'Instructions',
        'goal': 'A goal',
        'upvote_threshold': 5,
        'week_start': '2027-03-19',
        'tasks': [
          {'day_number': 1, 'title': 'First task', 'description': 'Details'},
        ],
      });
      expect(provider.saveStatus, ChallengeProviderStatus.success);
    });

    test('loads edit data and sends a complete PUT payload', () async {
      final service = FakeChallengeApiService()
        ..challengeResponse = _challengeJson();
      final provider = ChallengeFormProvider(service: service, challengeId: 7);
      addTearDown(provider.dispose);

      await provider.load();
      expect(provider.status, ChallengeProviderStatus.success);
      expect(provider.title, 'Existing challenge');
      expect(provider.tasks.single.dayNumber, '1');

      provider.updateField('title', 'Updated challenge');
      expect(await provider.save(), isTrue);

      expect(service.updatedId, 7);
      expect(service.partialUpdate, isFalse);
      expect(service.updatedBody?['title'], 'Updated challenge');
      expect(service.updatedBody?['week_start'], '2027-03-19');
      expect(service.updatedBody?['tasks'], [
        {
          'day_number': 1,
          'title': 'Existing task',
          'description': 'Task details',
        },
      ]);
    });

    test('validates duplicate days and prevents an eighth task', () async {
      final service = FakeChallengeApiService();
      final provider = ChallengeFormProvider(service: service);
      addTearDown(provider.dispose);
      _fillValidForm(provider);
      for (var index = 0; index < 6; index++) {
        provider.addTask();
      }

      expect(provider.addTask(), isFalse);
      provider.updateTask(1, dayNumber: '1', title: 'Duplicate day');
      expect(await provider.save(), isFalse);
      expect(
        provider.fieldErrors['tasks'],
        ChallengeStrings.validationDuplicateDay,
      );
      expect(service.createdBody, isNull);
    });

    test('maps nested API field errors for form display', () async {
      final service = FakeChallengeApiService()
        ..createError = const ChallengeApiException(
          message: ChallengeStrings.errorValidation,
          fieldErrors: {
            'week_start': ['Overlapping challenge dates.'],
          },
        );
      final provider = ChallengeFormProvider(service: service);
      addTearDown(provider.dispose);
      _fillValidForm(provider);

      expect(await provider.save(), isFalse);
      expect(provider.saveErrorMessage, ChallengeStrings.errorValidation);
      expect(
        provider.fieldErrors['week_start'],
        'Overlapping challenge dates.',
      );
    });

    test('restores tasks marked for removal', () {
      final provider = ChallengeFormProvider(
        service: FakeChallengeApiService(),
      );
      addTearDown(provider.dispose);
      provider.addTask();
      provider.removeTask(0);

      expect(provider.activeTasks, isEmpty);
      expect(provider.tasks.single.isRemoved, isTrue);

      provider.restoreTask(0);
      expect(provider.activeTasks, hasLength(1));
      expect(provider.tasks.single.isRemoved, isFalse);
    });
  });
}

void _fillValidForm(ChallengeFormProvider provider) {
  provider.updateField('title', 'A challenge');
  provider.updateField('background', 'Context');
  provider.updateField('description', 'Instructions');
  provider.updateField('goal', 'A goal');
  provider.updateField('upvote_threshold', '5');
  provider.updateField('week_start', '2027-03-19');
  provider.addTask();
  provider.updateTask(
    0,
    dayNumber: '1',
    title: 'First task',
    description: 'Details',
  );
}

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
  Map<String, dynamic> challengeResponse = _challengeJson();
  Map<String, dynamic>? createdBody;
  Map<String, dynamic>? updatedBody;
  int? updatedId;
  bool? partialUpdate;
  Object? createError;

  @override
  Future<Map<String, dynamic>> fetchChallenge(int challengeId) async => {
    ...challengeResponse,
    'id': challengeId,
  };

  @override
  Future<Map<String, dynamic>> createChallenge(
    Map<String, dynamic> body,
  ) async {
    if (createError case final error?) throw error;
    createdBody = body;
    return {'id': 8, ...body};
  }

  @override
  Future<Map<String, dynamic>> updateChallenge(
    int challengeId,
    Map<String, dynamic> body, {
    bool partial = false,
  }) async {
    updatedId = challengeId;
    updatedBody = body;
    partialUpdate = partial;
    return {'id': challengeId, ...body};
  }
}
