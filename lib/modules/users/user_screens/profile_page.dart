import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/posts/data/posts_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/posts_repository.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';

import '../models/user_models.dart';
import '../state/session_user.dart';
import '../user_services/users_api.dart';
import '../user_ui/ui_helpers.dart';
import '../user_ui/user_avatar.dart';

const int _badgePreviewCount = 6;

/// Your own profile (leave [userId] null) or someone else's.
class ProfilePage extends StatefulWidget {
  final String? userId;
  final String? refreshToken;

  const ProfilePage({super.key, this.userId, this.refreshToken});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final bool _isOwn;
  late Future<UserProfile> _future;
  bool _showAllBadges = false;
  bool _followBusy = false;
  bool _logoutBusy = false;

  var _postsRefreshToken = 0;

  @override
  void initState() {
    super.initState();
    final myId = context.read<SessionUser>().id;
    _isOwn = widget.userId == null || widget.userId == myId;
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isOwn &&
        widget.refreshToken != null &&
        widget.refreshToken != oldWidget.refreshToken) {
      _reload();
    }
  }

  Future<UserProfile> _load() async {
    final session = context.read<SessionUser>();
    final api = UsersApi(
      context.read<CookieRequest>(),
      context.read<ApiClient>(),
    );
    if (!_isOwn) return api.profile(widget.userId!);

    final profile = await api.me();
    // keeps the shared session info fresh (also after an app restart)
    session.setUser(
      id: profile.id,
      username: profile.username,
      isModerator: profile.isModerator,
      avatarUrl: profile.avatarUrl,
    );
    return profile;
  }

  void _reload() => setState(() {
    _future = _load();
    _postsRefreshToken++;
  });

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _future = next;
      _postsRefreshToken++;
    });
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _logout() async {
    if (_logoutBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _logoutBusy) return;

    final request = context.read<CookieRequest>();
    final session = context.read<SessionUser>();
    _logoutBusy = true;
    try {
      await UsersApi(
        request,
        context.read<ApiClient>(),
      ).logout(accountId: session.id);
      session.clear();
      if (mounted) context.goNamed('login');
    } on Exception {
      if (mounted) showSnack(context, 'Could not log out. Please try again.');
    } finally {
      _logoutBusy = false;
    }
  }

  Future<void> _toggleFollow(UserProfile profile) async {
    setState(() => _followBusy = true);
    final api = UsersApi(
      context.read<CookieRequest>(),
      context.read<ApiClient>(),
    );
    try {
      if (profile.isFollowing) {
        await api.unfollow(profile.id);
      } else {
        await api.follow(profile.id);
      }
      profile.isFollowing = !profile.isFollowing;
      if (mounted) {
        showSnack(
          context,
          profile.isFollowing
              ? 'You are now following ${profile.username}.'
              : 'You unfollowed ${profile.username}.',
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _openLink(String url) async {
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) showSnack(context, 'Could not open the link.');
    } catch (_) {
      if (mounted) showSnack(context, 'Could not open the link.');
    }
  }

  Future<void> _onMenu(String value) async {
    switch (value) {
      case 'edit':
        final refreshToken = widget.refreshToken;
        await context.pushNamed('profile-edit');
        if (mounted && widget.refreshToken == refreshToken) _reload();
        break;
      case 'logout':
        await _logout();
        break;
      case 'delete':
        await context.pushNamed('delete-account');
        if (mounted) _reload();
        break;
    }
  }

  String _date(String iso) => iso.length >= 10 ? iso.substring(0, 10) : iso;

  @override
  Widget build(BuildContext context) {
    return BasePage(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isOwn ? 'My profile' : 'Profile',
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                    ),
                    if (_isOwn)
                      PopupMenuButton<String>(
                        onSelected: _onMenu,
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'logout', child: Text('Logout')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete account'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<UserProfile>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        message: errorMessage(snapshot.error!),
                        onRetry: _reload,
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: _buildProfile(snapshot.data!),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfile(UserProfile profile) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final badges = _showAllBadges
        ? profile.badges
        : profile.badges.take(_badgePreviewCount).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                UserAvatar(
                  url: profile.avatarUrl,
                  username: profile.username,
                  radius: 48,
                ),
                const SizedBox(height: 12),
                Text(profile.username, style: textTheme.headlineMedium),
                if (profile.fullName.isNotEmpty)
                  Text(profile.fullName, style: textTheme.bodyMedium),
                if (profile.isModerator)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Chip(label: Text('Moderator')),
                  ),
                const SizedBox(height: 12),
                Text(
                  profile.bio.isEmpty ? 'No bio yet.' : profile.bio,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => context.pushNamed(
                        'following',
                        pathParameters: {'userId': profile.id},
                        queryParameters: {'username': profile.username},
                      ),
                      child: Text('${profile.followingCount} following'),
                    ),
                    if (profile.followersCount != null)
                      TextButton(
                        onPressed: () => context.pushNamed(
                          'followers',
                          pathParameters: {'userId': profile.id},
                          queryParameters: {'username': profile.username},
                        ),
                        child: Text('${profile.followersCount} followers'),
                      ),
                  ],
                ),
                if (_isOwn) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _onMenu('edit'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit profile'),
                    ),
                  ),
                ],
                if (!_isOwn)
                  profile.isFollowing
                      ? OutlinedButton(
                          onPressed: _followBusy
                              ? null
                              : () => _toggleFollow(profile),
                          child: const Text('Unfollow'),
                        )
                      : FilledButton(
                          onPressed: _followBusy
                              ? null
                              : () => _toggleFollow(profile),
                          child: const Text('Follow'),
                        ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(
                  Icons.spa_outlined,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Zen points', style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        profile.zenPoints?.toString() ?? 'Not available',
                        style: profile.zenPoints == null
                            ? textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              )
                            : textTheme.headlineMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Badges', style: textTheme.headlineMedium),
                const SizedBox(height: 8),
                if (profile.badges.isEmpty) const Text('No badges yet.'),
                for (final badge in badges)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: badge.iconUrl.isEmpty
                        ? const Icon(Icons.workspace_premium, size: 36)
                        : Image.network(
                            badge.iconUrl,
                            width: 36,
                            height: 36,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.workspace_premium, size: 36),
                          ),
                    title: Text(badge.name),
                    subtitle: Text(
                      [
                        if (badge.description.isNotEmpty) badge.description,
                        'Earned ${_date(badge.earnedAt)}',
                      ].join('\n'),
                    ),
                  ),
                if (profile.badges.length > _badgePreviewCount)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _showAllBadges = !_showAllBadges),
                      child: Text(
                        _showAllBadges
                            ? 'Show less'
                            : 'Show all (${profile.badges.length})',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Links', style: textTheme.headlineMedium),
                const SizedBox(height: 8),
                if (profile.socialLinks.isEmpty) const Text('No links yet.'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final link in profile.socialLinks)
                      ActionChip(
                        label: Text(link.platformDisplay),
                        onPressed: () => _openLink(link.url),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _UserPosts(key: ValueKey(_postsRefreshToken), userId: profile.id),
      ],
    );
  }
}

class _UserPosts extends StatefulWidget {
  const _UserPosts({super.key, required this.userId});

  final String userId;

  @override
  State<_UserPosts> createState() => _UserPostsState();
}

class _UserPostsState extends State<_UserPosts> {
  late final ApiClient _apiClient;
  late final PostsRepository _repository;
  late Future<List<Post>> _future;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient();
    _repository = PostsRepository(PostsApiService(_apiClient), _apiClient);
    _future = _load();
  }

  @override
  void dispose() {
    _apiClient.close();
    super.dispose();
  }

  Future<List<Post>> _load() async {
    final posts = await _repository.getPosts();
    return posts
        .where((post) => post.userId == widget.userId)
        .toList(growable: false);
  }

  void _reload() => setState(() {
    _future = _load();
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Text('Posts', style: textTheme.headlineMedium),
        ),
        FutureBuilder<List<Post>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Could not load posts.'),
                    TextButton(
                      onPressed: _reload,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              );
            }
            final posts = snapshot.data ?? const <Post>[];
            if (posts.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('No posts yet. The story starts here!'),
                ),
              );
            }
            return Column(
              children: [
                for (final post in posts) ...[
                  PostCard(
                    post: post,
                    onDelete: () async {
                      await _repository.deletePost(post.id);
                      if (mounted) _reload();
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
