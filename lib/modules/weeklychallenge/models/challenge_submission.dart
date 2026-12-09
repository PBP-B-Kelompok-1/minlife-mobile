/// A leaderboard entry created by a post tagged for the active challenge.
class ChallengeSubmission {
  /// Creates a challenge submission.
  const ChallengeSubmission({
    required this.id,
    required this.score,
    required this.createdAt,
    required this.user,
    required this.post,
  });

  /// Creates a submission from a contract-shaped JSON object.
  factory ChallengeSubmission.fromJson(Map<String, dynamic> json) =>
      ChallengeSubmission(
        id: json['id'] as int,
        score: json['score'] as int,
        createdAt: DateTime.parse(json['created_at'] as String),
        user: ChallengeSubmissionUser.fromJson(
          json['user'] as Map<String, dynamic>,
        ),
        post: ChallengeSubmissionPost.fromJson(
          json['post'] as Map<String, dynamic>,
        ),
      );

  final int id;
  final int score;
  final DateTime createdAt;
  final ChallengeSubmissionUser user;
  final ChallengeSubmissionPost post;
}

/// The author included in a challenge submission.
class ChallengeSubmissionUser {
  /// Creates submission author details.
  const ChallengeSubmissionUser({required this.id, required this.username});

  /// Creates author details from a contract-shaped JSON object.
  factory ChallengeSubmissionUser.fromJson(Map<String, dynamic> json) =>
      ChallengeSubmissionUser(
        id: json['id'] as String,
        username: json['username'] as String,
      );

  final String id;
  final String username;
}

/// Post details included in a challenge submission.
class ChallengeSubmissionPost {
  /// Creates submission post details.
  const ChallengeSubmissionPost({
    required this.id,
    required this.title,
    required this.imageUrl,
  });

  /// Creates post details from a contract-shaped JSON object.
  factory ChallengeSubmissionPost.fromJson(Map<String, dynamic> json) =>
      ChallengeSubmissionPost(
        id: json['id'] as String,
        title: json['title'] as String,
        imageUrl: json['image_url'] as String?,
      );

  final String id;
  final String title;
  final String? imageUrl;
}
