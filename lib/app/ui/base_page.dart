import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/theme.dart';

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
  const BaseAppBar({super.key});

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
  const NavItem({required this.label, required this.routeName});

  final String label;
  final String routeName;
}

class BaseDrawer extends StatelessWidget {
  const BaseDrawer({super.key});

  static const List<NavItem> navItems = [
    NavItem(label: 'home', routeName: 'home'),
    NavItem(label: 'announcements', routeName: 'announcements'),
    NavItem(label: 'journal', routeName: 'journal'),
    NavItem(label: 'weekly challenge', routeName: 'challenge'),
  ];
  // TODO: if logged out: login, register
  // if logged in: user profile, logged in as <username> label, logout button.

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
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
            ),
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
