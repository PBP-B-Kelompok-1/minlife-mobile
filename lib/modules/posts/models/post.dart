/// Post model, fields as returned by the Django posts REST API.
class Post {
  const Post({
    required this.id,
    required this.userId,
    required this.username,
    required this.avatarUrl,
    required this.title,
    required this.challengeImageUrl,
    required this.content,
    required this.tags,
    required this.voteCount,
    required this.userVoteValue,
    required this.commentCount,
    required this.createdAt,
    required this.updatedAt,
    required this.canUpdate,
    required this.canDelete,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    username: json['username'] as String,
    avatarUrl: json['avatar_url'] as String?,
    title: json['title'] as String,
    challengeImageUrl: json['challenge_image_url'] as String?,
    content: json['content'] as String,
    tags: (json['tags'] as List<dynamic>)
        .map((tag) => PostTag.fromJson(tag as Map<String, dynamic>))
        .toList(growable: false),
    voteCount: json['vote_count'] as int,
    userVoteValue: json['user_vote_value'] as int,
    commentCount: json['comment_count'] as int,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: json['updated_at'] == null
        ? null
        : DateTime.parse(json['updated_at'] as String),
    canUpdate: json['can_update'] as bool,
    canDelete: json['can_delete'] as bool,
  );

  final String id;
  final String userId;
  final String username;
  final String? avatarUrl;
  final String title;
  final String? challengeImageUrl;
  final String content;
  final List<PostTag> tags;
  final int voteCount;
  final int userVoteValue;
  final int commentCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool canUpdate;
  final bool canDelete;
}

class PostTag {
  const PostTag({required this.id, required this.title});

  factory PostTag.fromJson(Map<String, dynamic> json) =>
      PostTag(id: json['id'] as String, title: json['title'] as String);

  final String id;
  final String title;
}
