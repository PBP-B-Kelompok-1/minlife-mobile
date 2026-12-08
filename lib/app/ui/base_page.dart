import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:minlife_mobile/modules/users/user_ui/user_avatar.dart';
import 'package:provider/provider.dart';

class BasePage extends StatelessWidget {
  const BasePage({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.endDrawer,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? endDrawer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar ?? const BaseAppBar(),
      body: SafeArea(child: body),
      floatingActionButton: floatingActionButton,
      endDrawer: endDrawer ?? BaseDrawer(),
    );
  }
}

class BaseAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BaseAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      title: RichText(
        text: TextSpan(
          style: Theme.of(context).appBarTheme.titleTextStyle,
          children: [
            const TextSpan(
              text: 'minlife',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: ' community'),
          ],
        ),
      ),
      actions: [
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Open navigation menu',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
      ],
    );
  }
}

class NavItem {
  const NavItem({required this.label, required this.routeName, this.icon});

  final String label;
  final String routeName;
  final IconData? icon;
}

class BaseDrawer extends StatelessWidget {
  const BaseDrawer({super.key});

  static const List<NavItem> navItems = [
    NavItem(label: 'home', routeName: 'home'),
    NavItem(label: 'journal', routeName: 'journal'),
    NavItem(label: 'weekly challenge', routeName: 'challenge'),
    NavItem(
      label: 'Find people in the community',
      routeName: 'people-search',
      icon: Icons.search,
    ),
  ];
  // TODO: if logged out: login, register
  // if logged in: user profile, logged in as <username> label, logout button.

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionUser>();
    final profileTextColor = Theme.of(context).colorScheme.onPrimaryContainer;

    return Drawer(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 24, 12, 20),
            child: RichText(
              text: TextSpan(
                style: Theme.of(context).appBarTheme.titleTextStyle,
                children: [
                  const TextSpan(
                    text: 'minlife',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: ' community'),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final item in navItems)
                  ListTile(
                    leading: item.icon == null ? null : Icon(item.icon),
                    title: Text(item.label),
                    onTap: () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context);
                      if (item.routeName == 'people-search' &&
                          !session.isLoggedIn) {
                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Join the community'),
                            content: const Text(
                              'Please log in or register to find people in '
                              'the community.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext),
                                child: const Text('Not now'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext);
                                  router.pushNamed('login');
                                },
                                child: const Text('Login'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext);
                                  router.pushNamed('register');
                                },
                                child: const Text('Register'),
                              ),
                            ],
                          ),
                        );
                        return;
                      }
                      context.goNamed(item.routeName);
                    },
                  ),
              ],
            ),
          ),
          if (session.isLoggedIn)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: UserAvatar(
                      url: session.avatarUrl ?? '',
                      username: session.username ?? '',
                    ),
                    title: Text(
                      'Profile',
                      style: TextStyle(color: profileTextColor),
                    ),
                    subtitle: session.username == null
                        ? null
                        : Text(
                            'Logged in as ${session.username}',
                            style: TextStyle(color: profileTextColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    onTap: () {
                      Navigator.pop(context);
                      context.pushNamed('profile');
                    },
                  ),
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(context);
                          context.pushNamed('login');
                        },
                        child: const Text('Login'),
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          context.pushNamed('register');
                        },
                        child: const Text('Register'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
