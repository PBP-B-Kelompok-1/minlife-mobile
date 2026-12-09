import 'challenge_badge.dart';
import 'challenge_task.dart';

/// A challenge list item or full detail response.
class Challenge {
  /// Creates a challenge from the fields available in its response.
  const Challenge({
    required this.id,
    required this.title,
    required this.weekStart,
    required this.status,
    this.weekEnd,
    this.upvoteThreshold,
    this.submissionCount,
    this.badge,
    this.background,
    this.description,
    this.goal,
    this.createdById,
    this.createdByUsername,
    this.createdAt,
    this.currentDay,
    this.hasSubmitted,
    this.tasks,
    this.isTeaser,
  });

  /// Creates a challenge from a contract-shaped JSON object.
  factory Challenge.fromJson(Map<String, dynamic> json) {
    final createdBy = json['created_by'] as Map<String, dynamic>?;
    final badge = json['badge'] as Map<String, dynamic>?;
    final taskItems = json['tasks'] as List<dynamic>?;

    return Challenge(
      id: json['id'] as int,
      title: json['title'] as String,
      weekStart: DateTime.parse(json['week_start'] as String),
      status: json['status'] as String,
      weekEnd: json['week_end'] == null
          ? null
          : DateTime.parse(json['week_end'] as String),
      upvoteThreshold: json['upvote_threshold'] as int?,
      submissionCount: json['submission_count'] as int?,
      badge: badge == null ? null : ChallengeBadge.fromJson(badge),
      background: json['background'] as String?,
      description: json['description'] as String?,
      goal: json['goal'] as String?,
      createdById: createdBy?['id'] as String?,
      createdByUsername: createdBy?['username'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      currentDay: json['current_day'] as int?,
      hasSubmitted: json['has_submitted'] as bool?,
      tasks: taskItems
          ?.map((item) => ChallengeTask.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      isTeaser: json['is_teaser'] as bool?,
    );
  }

  final int id;
  final String title;
  final DateTime weekStart;
  final DateTime? weekEnd;
  final String status;
  final int? upvoteThreshold;
  final int? submissionCount;
  final ChallengeBadge? badge;
  final String? background;
  final String? description;
  final String? goal;
  final String? createdById;
  final String? createdByUsername;
  final DateTime? createdAt;
  final int? currentDay;
  final bool? hasSubmitted;
  final List<ChallengeTask>? tasks;
  final bool? isTeaser;
}
