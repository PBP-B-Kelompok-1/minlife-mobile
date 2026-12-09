import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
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
    this.backgroundColor,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? endDrawer;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: appBar ?? const BaseAppBar(),
      body: SafeArea(child: body),
      floatingActionButton: floatingActionButton,
      endDrawer: endDrawer ?? BaseDrawer(),
    );
  }
}

class BaseAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BaseAppBar({super.key, this.showBackButton = false});

  final bool showBackButton;

  static const _height = 68.0;
  static const _inset = 10.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height + _inset);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_inset, _inset, _inset, 0),
          child: AppBar(
            primary: false,
            toolbarHeight: _height,
            automaticallyImplyLeading: false,
            leading: showBackButton
                ? IconButton(
                    tooltip: 'Back',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.goNamed('home');
                      }
                    },
                    icon: const Icon(Icons.arrow_back),
                  )
                : null,
            titleSpacing: 28,
            actionsPadding: const EdgeInsetsDirectional.only(end: 14),
            elevation: 3,
            scrolledUnderElevation: 3,
            shadowColor: Colors.black45,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            title: const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'minlife',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: ' community'),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Open navigation menu',
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                  icon: SvgPicture.asset('assets/shared/menu.svg'),
                ),
              ),
            ],
          ),
        ),
      ),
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
    NavItem(label: 'announcements', routeName: 'announcements'),
    NavItem(label: 'journal', routeName: 'journal'),
    NavItem(label: 'weekly challenge', routeName: 'challenge'),
    NavItem(
      label: 'Find people in the community',
      routeName: 'people-search',
      icon: Icons.search,
    ),
  ];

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
                                onPressed: () => Navigator.pop(dialogContext),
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
