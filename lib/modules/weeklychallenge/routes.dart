import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_detail_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_form_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_list_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/current_challenge_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/challenge_form_page.dart';
import 'package:minlife_mobile/modules/weeklychallenge/ui/challenge_detail_page.dart';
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

  GoRoute(
    name: 'challenge-detail',
    path: '/challenge-detail/:challengeId',
    builder: (context, state) {
      final request = context.read<CookieRequest>();
      final apiClient = context.read<ApiClient>();
      final challengeId = int.parse(state.pathParameters['challengeId']!);
      return ChangeNotifierProvider(
        create: (_) {
          final provider = ChallengeDetailProvider(
            service: ChallengeApiService(request, apiClient),
            challengeId: challengeId,
          );
          unawaited(provider.load());
          return provider;
        },
        child: const ChallengeDetailPage(),
      );
    },
  ),

  GoRoute(
    name: 'challenge-create',
    path: '/challenge-create',
    builder: (context, state) {
      final request = context.read<CookieRequest>();
      final apiClient = context.read<ApiClient>();
      return ChangeNotifierProvider(
        create: (_) => ChallengeFormProvider(
          service: ChallengeApiService(request, apiClient),
        ),
        child: const ChallengeFormPage(),
      );
    },
  ),
  GoRoute(
    name: 'challenge-edit',
    path: '/challenge-edit/:challengeId',
    builder: (context, state) {
      final request = context.read<CookieRequest>();
      final apiClient = context.read<ApiClient>();
      final challengeId = int.parse(state.pathParameters['challengeId']!);
      return ChangeNotifierProvider(
        create: (_) {
          final provider = ChallengeFormProvider(
            service: ChallengeApiService(request, apiClient),
            challengeId: challengeId,
          );
          unawaited(provider.load());
          return provider;
        },
        child: const ChallengeFormPage(),
      );
    },
  ),
];
