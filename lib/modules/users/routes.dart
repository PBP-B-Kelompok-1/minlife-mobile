import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/delete_account_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/edit_profile_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/follow_list_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/login_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/profile_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/register_page.dart';
import 'package:minlife_mobile/modules/users/user_screens/search_page.dart';

final usersRoutes = <RouteBase>[
  GoRoute(
    name: 'users',
    path: '/users',
    builder: (context, state) => const BasePage(body: Text('users')),
  ),
  GoRoute(
    name: 'login',
    path: '/login',
    builder: (context, state) => LoginPage(
      onSuccess: () {
        if (state.uri.queryParameters['returnTo'] == 'previous') {
          context.pop();
        } else {
          context.goNamed('profile');
        }
      },
    ),
  ),
  GoRoute(
    name: 'register',
    path: '/register',
    builder: (context, state) => const RegisterPage(),
  ),
  GoRoute(
    name: 'profile',
    path: '/profile',
    builder: (context, state) =>
        ProfilePage(refreshToken: state.uri.queryParameters['refresh']),
  ),
  GoRoute(
    name: 'user-profile',
    path: '/users/:userId',
    builder: (context, state) =>
        ProfilePage(userId: state.pathParameters['userId']),
  ),
  GoRoute(
    name: 'people-search',
    path: '/people/search',
    builder: (context, state) => const SearchPage(),
  ),
  GoRoute(
    name: 'following',
    path: '/users/:userId/following',
    builder: (context, state) => FollowListPage(
      userId: state.pathParameters['userId']!,
      username: state.uri.queryParameters['username'] ?? 'User',
      followers: false,
    ),
  ),
  GoRoute(
    name: 'followers',
    path: '/users/:userId/followers',
    builder: (context, state) => FollowListPage(
      userId: state.pathParameters['userId']!,
      username: state.uri.queryParameters['username'] ?? 'User',
      followers: true,
    ),
  ),
  GoRoute(
    name: 'profile-edit',
    path: '/profile/edit',
    builder: (context, state) => const EditProfilePage(),
  ),
  GoRoute(
    name: 'delete-account',
    path: '/profile/delete',
    builder: (context, state) => const DeleteAccountPage(),
  ),
];
