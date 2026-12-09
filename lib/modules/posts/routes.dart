import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/modules/posts/ui/frontpage.dart';
import 'package:minlife_mobile/modules/posts/ui/post_detail_page.dart';
import 'package:minlife_mobile/modules/posts/ui/post_form_page.dart';

final postsRoutes = <RouteBase>[
  GoRoute(
    name: 'posts',
    path: '/posts',
    builder: (context, state) => const Frontpage(),
  ),
  GoRoute(
    name: 'post-create',
    path: '/posts/create',
    builder: (context, state) => const PostFormPage(),
  ),
  GoRoute(
    name: 'post-edit',
    path: '/posts/:postId/edit',
    builder: (context, state) => PostFormPage(
      isEditing: true,
      postId: state.pathParameters['postId']!,
    ),
  ),
  GoRoute(
    name: 'post-detail',
    path: '/posts/:postId',
    builder: (context, state) =>
        PostDetailPage(postId: state.pathParameters['postId']!),
  ),
];
