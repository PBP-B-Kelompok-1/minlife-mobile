import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';

import '../models/user_models.dart';
import '../user_services/users_api.dart';
import '../user_ui/ui_helpers.dart';
import '../user_ui/user_avatar.dart';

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
    final api = UsersApi(
      context.read<CookieRequest>(),
      context.read<ApiClient>(),
    );
    return widget.followers
        ? api.followers(widget.userId)
        : api.following(widget.userId);
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final label = widget.followers ? 'followers' : 'following';
    return BasePage(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  '${widget.username} · $label',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),
              Expanded(
                child: FutureBuilder<List<UserSummary>>(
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
                    final people = snapshot.data!;
                    if (people.isEmpty) {
                      return const Center(child: Text('Nobody here yet.'));
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: people.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final person = people[index];
                        return Card(
                          child: ListTileTheme(
                            data: AppTheme.userListTileTheme,
                            child: ListTile(
                              leading: UserAvatar(
                                url: person.avatarUrl,
                                username: person.username,
                              ),
                              title: Text(person.username),
                              subtitle: person.fullName.isEmpty
                                  ? null
                                  : Text(person.fullName),
                              onTap: () => context.pushNamed(
                                'user-profile',
                                pathParameters: {'userId': person.id},
                              ),
                            ),
                          ),
                        );
                      },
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
}
