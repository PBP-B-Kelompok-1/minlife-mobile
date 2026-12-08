import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:provider/provider.dart';

Future<bool> requireLogin(BuildContext context) async {
  if (context.read<SessionUser>().isLoggedIn) return true;

  await context.pushNamed<void>(
    'login',
    queryParameters: const {'returnTo': 'previous'},
  );
  return context.mounted && context.read<SessionUser>().isLoggedIn;
}
