import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../users_api.dart';
import '../user_models.dart';
import '../session_user.dart';
import 'delete_account_page.dart';
import 'edit_profile_page.dart';
import 'follow_list_page.dart';
import 'search_page.dart';
import 'ui_helpers.dart';
import 'user_avatar.dart';

const int _badgePreviewCount = 6;

/// Your own profile (leave [userId] null) or someone else's.
class ProfilePage extends StatefulWidget {
  final String? userId;

  const ProfilePage({super.key, this.userId});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final bool _isOwn;
  late Future<UserProfile> _future;
  bool _showAllBadges = false;
  bool _followBusy = false;

  @override
  void initState() {
    super.initState();
    final myId = context.read<SessionUser>().id;
    _isOwn = widget.userId == null || widget.userId == myId;
    _future = _load();
  }

  Future<UserProfile> _load() async {
    final session = context.read<SessionUser>();
    final api = UsersApi(context.read<CookieRequest>());
    if (!_isOwn) return api.profile(widget.userId!);

    final profile = await api.me();
    // keeps the shared session info fresh (also after an app restart)
    session.setUser(
      id: profile.id,
      username: profile.username,
      isModerator: profile.isModerator,
    );
    return profile;
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) _reload(); // counts or details may have changed
  }

  Future<void> _logout() async {
    final request = context.read<CookieRequest>();
    final session = context.read<SessionUser>();
    try {
      await UsersApi(request).logout();
    } catch (_) {}
    if (!mounted) return;
    session.clear();
    context.goNamed('login');
  }

  Future<void> _toggleFollow(UserProfile profile) async {
    setState(() => _followBusy = true);
    final api = UsersApi(context.read<CookieRequest>());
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

  void _onMenu(String value) {
    switch (value) {
      case 'edit':
        _push(const EditProfilePage());
      case 'logout':
        _logout();
      case 'delete':
        _push(const DeleteAccountPage());
    }
  }

  String _date(String iso) => iso.length >= 10 ? iso.substring(0, 10) : iso;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isOwn ? 'My profile' : 'Profile'),
        actions: [
          if (_isOwn)
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Find people',
              onPressed: () => _push(const SearchPage()),
            ),
          if (_isOwn)
            PopupMenuButton<String>(
              onSelected: _onMenu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit profile')),
                PopupMenuItem(value: 'logout', child: Text('Logout')),
                PopupMenuItem(value: 'delete', child: Text('Delete account')),
              ],
            ),
        ],
      ),
      body: FutureBuilder<UserProfile>(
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
        // ---- header
        Column(
          children: [
            UserAvatar(
              url: profile.avatarUrl,
              username: profile.username,
              radius: 48,
            ),
            const SizedBox(height: 12),
            Text(profile.username, style: textTheme.headlineSmall),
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
                  onPressed: () => _push(
                    FollowListPage(
                      userId: profile.id,
                      username: profile.username,
                      followers: false,
                    ),
                  ),
                  child: Text('${profile.followingCount} following'),
                ),
                if (profile.followersCount !=
                    null) // only sent for your own profile
                  TextButton(
                    onPressed: () => _push(
                      FollowListPage(
                        userId: profile.id,
                        username: profile.username,
                        followers: true,
                      ),
                    ),
                    child: Text('${profile.followersCount} followers'),
                  ),
              ],
            ),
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
        const SizedBox(height: 24),

        // ---- badges
        Text('Badges', style: textTheme.titleMedium),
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
              onPressed: () => setState(() => _showAllBadges = !_showAllBadges),
              child: Text(
                _showAllBadges
                    ? 'Show less'
                    : 'Show all (${profile.badges.length})',
              ),
            ),
          ),
        const SizedBox(height: 24),

        // ---- links
        Text('Links', style: textTheme.titleMedium),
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

        // TODO(posts): the user's latest posts go here once the posts API can filter by author
      ],
    );
  }
}
