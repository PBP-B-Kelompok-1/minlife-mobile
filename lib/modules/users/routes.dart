import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/login_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/profile_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/register_page.dart';

final usersRoutes = <RouteBase>[
  GoRoute(
    name: 'users',
    path: '/users',
    builder: (context, state) => const BasePage(body: Text('users')),
  ),
  GoRoute(
    name: 'login',
    path: '/login',
    builder: (context, state) =>
        LoginPage(onSuccess: () => context.goNamed('profile')),
  ),
  GoRoute(
    name: 'register',
    path: '/register',
    builder: (context, state) => const RegisterPage(),
  ),
  GoRoute(
    name: 'profile',
    path: '/profile',
    builder: (context, state) => const ProfilePage(),
  ),
];
