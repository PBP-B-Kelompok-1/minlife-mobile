import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../users_api.dart';
import '../user_models.dart';
import 'profile_page.dart';
import 'ui_helpers.dart';
import 'user_avatar.dart';

/// Who [username] follows, or (for your own profile only) who follows them.
class FollowListPage extends StatefulWidget {
  final String userId;
  final String username;
  final bool followers;

  const FollowListPage({
    super.key,
    required this.userId,
    required this.username,
    required this.followers,
  });

  @override
  State<FollowListPage> createState() => _FollowListPageState();
}

class _FollowListPageState extends State<FollowListPage> {
  late Future<List<UserSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<UserSummary>> _load() {
    final api = UsersApi(context.read<CookieRequest>());
    return widget.followers ? api.followers(widget.userId) : api.following(widget.userId);
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final label = widget.followers ? 'followers' : 'following';
    return Scaffold(
      appBar: AppBar(title: Text('${widget.username}: $label')),
      body: FutureBuilder<List<UserSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(message: errorMessage(snapshot.error!), onRetry: _reload);
          }
          final people = snapshot.data!;
          if (people.isEmpty) {
            return const Center(child: Text('Nobody here yet.'));
          }
          return ListView.builder(
            itemCount: people.length,
            itemBuilder: (context, index) {
              final person = people[index];
              return ListTile(
                leading: UserAvatar(url: person.avatarUrl, username: person.username),
                title: Text(person.username),
                subtitle: person.fullName.isEmpty ? null : Text(person.fullName),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProfilePage(userId: person.id)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}