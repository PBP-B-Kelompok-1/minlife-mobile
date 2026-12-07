/// A comment, including any replies, as returned by the Django posts API.
class Comment {
  const Comment({
    required this.id,
    required this.userId,
    required this.username,
    required this.avatarUrl,
    required this.content,
    required this.isDeleted,
    required this.userVoteValue,
    required this.replies,
    required this.replyCount,
    required this.voteCount,
    required this.canDelete,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
    id: json['id'] as String,
    userId: json['user_id'] as String?,
    username: json['username'] as String,
    avatarUrl: json['avatar_url'] as String?,
    content: json['content'] as String,
    isDeleted: json['is_deleted'] as bool,
    userVoteValue: json['user_vote_value'] as int,
    replies: (json['replies'] as List<dynamic>)
        .map((reply) => Comment.fromJson(reply as Map<String, dynamic>))
        .toList(growable: false),
    replyCount: json['reply_count'] as int,
    voteCount: json['vote_count'] as int,
    canDelete: json['can_delete'] as bool,
  );

  final String id;
  final String? userId;
  final String username;
  final String? avatarUrl;
  final String content;
  final bool isDeleted;
  final int userVoteValue;
  final List<Comment> replies;
  final int replyCount;
  final int voteCount;
  final bool canDelete;
}
