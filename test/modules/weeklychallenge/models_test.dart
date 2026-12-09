import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_capabilities.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_page.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_submission.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_task.dart';

void main() {
  group('Challenge', () {
    test('parses teaser fields and leaves omitted fields null', () {
      final challenge = Challenge.fromJson({
        'id': 2,
        'title': 'Future reset',
        'week_start': '2026-11-23',
        'status': 'upcoming',
        'is_teaser': true,
      });

      expect(challenge.id, 2);
      expect(challenge.title, 'Future reset');
      expect(challenge.weekStart, DateTime(2026, 11, 23));
      expect(challenge.isTeaser, isTrue);
      expect(challenge.weekEnd, isNull);
      expect(challenge.upvoteThreshold, isNull);
      expect(challenge.submissionCount, isNull);
      expect(challenge.badge, isNull);
      expect(challenge.tasks, isNull);
    });

    test('parses full response, empty badge icon, and null current day', () {
      final challenge = Challenge.fromJson({
        'id': 1,
        'title': 'Digital reset',
        'week_start': '2026-11-16',
        'week_end': '2026-11-22',
        'status': 'upcoming',
        'upvote_threshold': 10,
        'submission_count': 0,
        'badge': {
          'id': 4,
          'name': 'Digital reset Badge',
          'description': 'Selesaikan challenge: Digital reset',
          'icon_url': '',
        },
        'background': 'Context',
        'description': 'What to do',
        'goal': 'Expected result',
        'created_by': {'id': 'user-id', 'username': 'moderator'},
        'created_at': '2026-11-15T10:00:00+07:00',
        'current_day': null,
        'has_submitted': false,
        'tasks': [
          {
            'id': 7,
            'day_number': 1,
            'date': '2026-11-16',
            'title': 'Clear one drawer',
            'description': 'Keep useful items.',
          },
        ],
        'is_teaser': false,
      });

      expect(challenge.weekEnd, DateTime(2026, 11, 22));
      expect(challenge.badge?.iconUrl, '');
      expect(challenge.currentDay, isNull);
      expect(challenge.hasSubmitted, isFalse);
      expect(challenge.createdByUsername, 'moderator');
      expect(challenge.createdAt, DateTime.parse('2026-11-15T10:00:00+07:00'));
      expect(challenge.tasks, hasLength(1));
      expect(challenge.tasks!.single.date, DateTime(2026, 11, 16));
      expect(challenge.isTeaser, isFalse);
    });

    test('leaves isTeaser null when ordinary list items omit the field', () {
      final challenge = Challenge.fromJson({
        'id': 1,
        'title': 'Digital reset',
        'week_start': '2026-11-16',
        'week_end': '2026-11-22',
        'status': 'open',
        'upvote_threshold': 10,
        'submission_count': 3,
        'badge': null,
      });

      expect(challenge.isTeaser, isNull);
      expect(challenge.badge, isNull);
    });
  });

  test('parses paginated challenge results', () {
    final page = ChallengePage.fromJson({
      'count': 1,
      'next': null,
      'previous': null,
      'results': [
        {
          'id': 2,
          'title': 'Future reset',
          'week_start': '2026-11-23',
          'status': 'upcoming',
          'is_teaser': true,
        },
      ],
    });

    expect(page.count, 1);
    expect(page.next, isNull);
    expect(page.previous, isNull);
    expect(page.results.single.isTeaser, isTrue);
  });

  test('parses challenge capabilities', () {
    final capabilities = ChallengeCapabilities.fromJson({
      'can_create': true,
      'can_change': false,
      'can_delete': false,
    });

    expect(capabilities.canCreate, isTrue);
    expect(capabilities.canChange, isFalse);
    expect(capabilities.canDelete, isFalse);
  });

  test('parses a submission and its nested post and user', () {
    final submission = ChallengeSubmission.fromJson({
      'id': 1,
      'score': 2,
      'created_at': '2026-11-17T09:30:00+07:00',
      'user': {'id': 'user-uuid', 'username': 'nara'},
      'post': {
        'id': 'post-uuid',
        'title': 'First submission',
        'image_url': null,
      },
    });

    expect(submission.id, 1);
    expect(submission.score, 2);
    expect(submission.user.username, 'nara');
    expect(submission.post.id, 'post-uuid');
    expect(submission.post.imageUrl, isNull);
  });

  test('parses task dates as date-only values', () {
    final task = ChallengeTask.fromJson({
      'id': 9,
      'day_number': 1,
      'date': '2026-11-16',
      'title': 'Clear one drawer',
      'description': '',
    });

    expect(task.date, DateTime(2026, 11, 16));
    expect(task.description, isEmpty);
  });
}
