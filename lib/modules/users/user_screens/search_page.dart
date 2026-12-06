import 'dart:async';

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

const String _hint = 'Type at least 2 characters to search.';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0; // lets us ignore answers to outdated searches
  List<UserSummary> _results = [];
  final Set<String> _busyIds = {};
  String _status = _hint;
  bool _loading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      _requestId++;
      setState(() {
        _results = [];
        _loading = false;
        _status = _hint;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(query));
  }

  Future<void> _search(String query) async {
    final id = ++_requestId;
    setState(() => _loading = true);
    try {
      final users = await UsersApi(
        context.read<CookieRequest>(),
        context.read<ApiClient>(),
      ).search(query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = users;
        _status = users.isEmpty ? 'No users found.' : '';
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = [];
        _status = errorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _toggleFollow(UserSummary user) async {
    setState(() => _busyIds.add(user.id));
    final api = UsersApi(
      context.read<CookieRequest>(),
      context.read<ApiClient>(),
    );
    try {
      if (user.isFollowing) {
        await api.unfollow(user.id);
      } else {
        await api.follow(user.id);
      }
      user.isFollowing = !user.isFollowing;
      if (mounted) {
        showSnack(
          context,
          user.isFollowing
              ? 'You are now following ${user.username}.'
              : 'You unfollowed ${user.username}.',
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busyIds.remove(user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  'Find people',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      onChanged: _onChanged,
                      style: const TextStyle(color: AppColors.ink),
                      decoration: const InputDecoration(
                        hintText: 'Search by username or name...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                ),
              ),
              if (_loading) const LinearProgressIndicator(),
              if (_results.isEmpty && _status.isNotEmpty)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _status,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _results.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final user = _results[index];
                      final busy = _busyIds.contains(user.id);
                      return Card(
                        child: ListTileTheme(
                          data: AppTheme.userListTileTheme,
                          child: ListTile(
                            leading: UserAvatar(
                              url: user.avatarUrl,
                              username: user.username,
                            ),
                            title: Text(user.username),
                            subtitle: user.fullName.isEmpty
                                ? null
                                : Text(user.fullName),
                            onTap: () => context.pushNamed(
                              'user-profile',
                              pathParameters: {'userId': user.id},
                            ),
                            trailing: user.isFollowing
                                ? OutlinedButton(
                                    onPressed: busy
                                        ? null
                                        : () => _toggleFollow(user),
                                    child: const Text('Unfollow'),
                                  )
                                : FilledButton(
                                    onPressed: busy
                                        ? null
                                        : () => _toggleFollow(user),
                                    child: const Text('Follow'),
                                  ),
                          ),
                        ),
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
