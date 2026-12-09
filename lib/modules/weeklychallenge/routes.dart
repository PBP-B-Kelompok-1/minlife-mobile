import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_list_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/current_challenge_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/challenge_list_page.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/current_challenge_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

final challengeRoutes = <RouteBase>[
  GoRoute(
    name: 'challenge',
    path: '/challenge',
    builder: (context, state) {
      final request = context.read<CookieRequest>();
      final apiClient = context.read<ApiClient>();
      return ChangeNotifierProvider(
        create: (_) {
          final provider = CurrentChallengeProvider(
            ChallengeApiService(request, apiClient),
          );
          unawaited(provider.load());
          return provider;
        },
        child: const CurrentChallengePage(),
      );
    },
  ),
  GoRoute(
    name: 'challenge-list',
    path: '/challenge-list',
    builder: (context, state) {
      final request = context.read<CookieRequest>();
      final apiClient = context.read<ApiClient>();
      return ChangeNotifierProvider(
        create: (_) {
          final provider = ChallengeListProvider(
            ChallengeApiService(request, apiClient),
          );
          unawaited(provider.load());
          return provider;
        },
        child: const ChallengeListPage(),
      );
    },
  ),
];
