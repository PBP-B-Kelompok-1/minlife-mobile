import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';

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
  });

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _future = next;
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
    final textTheme = Theme.of(context).textTheme;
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
                    if (profile.zenPoints != null)
                      Text('Zen points: ${profile.zenPoints}'),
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
      ],
    );
  }
}
