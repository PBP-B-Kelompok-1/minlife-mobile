import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';

import '../state/session_user.dart';
import '../user_services/users_api.dart';
import '../user_ui/ui_helpers.dart';

class LoginPage extends StatefulWidget {
  /// Called after a successful login (e.g. to open the front page).
  /// If null, the page just closes itself.
  final VoidCallback? onSuccess;

  const LoginPage({super.key, this.onSuccess});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _username.text.trim();
    final password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      showSnack(context, 'Enter your username and password.');
      return;
    }

    setState(() => _busy = true);
    final session = context.read<SessionUser>();
    final api = UsersApi(
      context.read<CookieRequest>(),
      context.read<ApiClient>(),
    );
    try {
      final data = await api.login(username, password);
      session.setUser(
        id: data['id'] as String,
        username: data['username'] as String,
        isModerator: data['is_moderator'] == true,
        avatarUrl: data['avatar_url'] as String?,
      );
      if (!mounted) return;
      showSnack(context, 'Welcome back, ${data['username']}!');
      if (widget.onSuccess != null) {
        widget.onSuccess!();
      } else {
        Navigator.of(context).maybePop();
      }
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Welcome back',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Log in to continue to Minlife Community.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _username,
                      decoration: const InputDecoration(labelText: 'Username'),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _password,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? 'Logging in...' : 'Login'),
                    ),
                    TextButton(
                      onPressed: () => context.pushNamed('register'),
                      child: const Text("Don't have an account? Register"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
