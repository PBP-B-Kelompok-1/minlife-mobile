/// Platforms a user can attach a link for (same keys as the Django model).
class SocialPlatform {
  static const Map<String, String> labels = {
    'instagram': 'Instagram',
    'twitter': 'Twitter (X)',
    'youtube': 'YouTube',
    'linkedin': 'LinkedIn',
    'website': 'Website',
  };
}

class SocialLink {
  final int id;
  final String platform;
  final String platformDisplay;
  final String url;

  const SocialLink({
    required this.id,
    required this.platform,
    required this.platformDisplay,
    required this.url,
  });

  factory SocialLink.fromJson(Map<String, dynamic> json) => SocialLink(
        id: json['id'] as int,
        platform: json['platform'] as String,
        platformDisplay: json['platform_display'] as String,
        url: json['url'] as String,
      );
}

class UserBadge {
  final String name;
  final String description;
  final String iconUrl;
  final String earnedAt;

  const UserBadge({
    required this.name,
    required this.description,
    required this.iconUrl,
    required this.earnedAt,
  });

  factory UserBadge.fromJson(Map<String, dynamic> json) {
    final badge = json['badge'] as Map<String, dynamic>;
    return UserBadge(
      name: badge['name'] as String,
      description: (badge['description'] ?? '') as String,
      iconUrl: (badge['icon_url'] ?? '') as String,
      earnedAt: (json['earned_at'] ?? '') as String,
    );
  }
}

/// Compact user, as returned by search and the follow lists.
class UserSummary {
  final String id;
  final String username;
  final String fullName;
  final String avatarUrl;
  bool isFollowing;

  UserSummary({
    required this.id,
    required this.username,
    required this.fullName,
    required this.avatarUrl,
    required this.isFollowing,
  });

  factory UserSummary.fromJson(Map<String, dynamic> json) => UserSummary(
        id: json['id'] as String,
        username: json['username'] as String,
        fullName: (json['full_name'] ?? '') as String,
        avatarUrl: (json['avatar_url'] ?? '') as String,
        isFollowing: (json['is_following'] ?? false) as bool,
      );
}

/// Full profile, as returned by `/api/users/<id>/` and `/api/users/me/`.
class UserProfile {
  final String id;
  final String username;
  final String firstName;
  final String lastName;
  final String fullName;
  final String avatarUrl;
  final String bio;
  final bool isModerator;
  bool isFollowing;
  final int followingCount;
  final int? zenPoints;

  /// Only sent for your own profile (followers are private).
  final int? followersCount;
  final List<SocialLink> socialLinks;
  final List<UserBadge> badges;

  UserProfile({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.avatarUrl,
    required this.bio,
    required this.isModerator,
    required this.isFollowing,
    required this.followingCount,
    this.zenPoints,
    required this.followersCount,
    required this.socialLinks,
    required this.badges,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        username: json['username'] as String,
        firstName: (json['first_name'] ?? '') as String,
        lastName: (json['last_name'] ?? '') as String,
        fullName: (json['full_name'] ?? '') as String,
        avatarUrl: (json['avatar_url'] ?? '') as String,
        bio: (json['bio'] ?? '') as String,
        isModerator: (json['is_moderator'] ?? false) as bool,
        isFollowing: (json['is_following'] ?? false) as bool,
        followingCount: (json['following_count'] ?? 0) as int,
        zenPoints: json['zen_points'] as int?,
        followersCount: json['followers_count'] as int?,
        socialLinks: ((json['social_links'] ?? []) as List)
            .map((e) => SocialLink.fromJson(e as Map<String, dynamic>))
            .toList(),
        badges: ((json['badges'] ?? []) as List)
            .map((e) => UserBadge.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}