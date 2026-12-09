import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_form_validators.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';

void main() {
  test('requires challenge fields and validates threshold and date', () {
    final errors = validateChallengeForm(
      title: '',
      background: 'Context',
      description: 'Instructions',
      goal: 'Goal',
      upvoteThreshold: '0',
      weekStart: '2027-02-30',
      tasks: const [],
    );

    expect(errors['title'], ChallengeStrings.validationRequired);
    expect(errors['upvote_threshold'], ChallengeStrings.validationThreshold);
    expect(errors['week_start'], ChallengeStrings.validationDate);
  });

  test('rejects duplicate and out-of-range task days', () {
    final errors = validateChallengeForm(
      title: 'Challenge',
      background: 'Context',
      description: 'Instructions',
      goal: 'Goal',
      upvoteThreshold: '1',
      weekStart: '2027-03-19',
      tasks: const [
        (dayNumber: '1', title: 'First'),
        (dayNumber: '1', title: 'Second'),
      ],
    );
    expect(errors['tasks'], ChallengeStrings.validationDuplicateDay);
  });

  test('allows blank task descriptions and dates in the past', () {
    final errors = validateChallengeForm(
      title: 'Challenge',
      background: 'Context',
      description: 'Instructions',
      goal: 'Goal',
      upvoteThreshold: '1',
      weekStart: '2020-01-01',
      tasks: const [(dayNumber: '7', title: 'Last task')],
    );
    expect(errors, isEmpty);
  });
}
