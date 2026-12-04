import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/modules/posts/ui/frontpage.dart';

final postsRoutes = <RouteBase>[
  GoRoute(
    name: 'posts',
    path: '/posts',
    builder: (context, state) => const Frontpage(),
  ),
];
