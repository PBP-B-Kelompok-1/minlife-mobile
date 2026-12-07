import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
  const NavItem({required this.label, required this.routeName});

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
            padding: EdgeInsetsGeometry.fromLTRB(12, 24, 12, 20),
            child: RichText(
              text: TextSpan(
                style: Theme.of(context).appBarTheme.titleTextStyle,
                children: [
                  TextSpan(
                    text: 'minlife',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: ' community'),
                ],
              ),
            )
          ),
          for (final item in navItems)
            ListTile(
              title: Text(item.label),
              onTap: () {
                Navigator.pop(context);
                context.goNamed(item.routeName);
              },
            ),
        ],
      ),
    );
  }
}
