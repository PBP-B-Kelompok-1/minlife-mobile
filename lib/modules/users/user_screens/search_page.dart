import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../users_api.dart';
import '../user_models.dart';
import 'profile_page.dart';
import 'ui_helpers.dart';
import 'user_avatar.dart';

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
      final users = await UsersApi(context.read<CookieRequest>()).search(query);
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
    final api = UsersApi(context.read<CookieRequest>());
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
    return Scaffold(
      appBar: AppBar(title: const Text('Find people')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: _onChanged,
              decoration: const InputDecoration(
                hintText: 'Search by username or name...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_status.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_status),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final user = _results[index];
                final busy = _busyIds.contains(user.id);
                return ListTile(
                  leading: UserAvatar(url: user.avatarUrl, username: user.username),
                  title: Text(user.username),
                  subtitle: user.fullName.isEmpty ? null : Text(user.fullName),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ProfilePage(userId: user.id)),
                  ),
                  trailing: user.isFollowing
                      ? OutlinedButton(
                          onPressed: busy ? null : () => _toggleFollow(user),
                          child: const Text('Unfollow'),
                        )
                      : FilledButton(
                          onPressed: busy ? null : () => _toggleFollow(user),
                          child: const Text('Follow'),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
} 