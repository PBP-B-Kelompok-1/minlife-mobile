import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/config.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';
import 'package:minlife_mobile/modules/posts/data/quotes_repository.dart';
import 'package:minlife_mobile/modules/posts/data/quotes_api_service.dart';
import 'package:minlife_mobile/modules/posts/models/quote.dart';
import 'package:minlife_mobile/modules/posts/data/posts_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/posts_repository.dart';
import 'package:provider/provider.dart';
import 'package:minlife_mobile/modules/users/user_ui/login_guard.dart';

/// The community feed landing page.
class Frontpage extends StatefulWidget {
  const Frontpage({super.key});

  @override
  State<Frontpage> createState() => _FrontpageState();
}

class _FrontpageState extends State<Frontpage> {
  final _quoteKey = GlobalKey<_RandomQuoteState>();
  final _announcementKey = GlobalKey<_LatestAnnouncementState>();
  final _postsFeedKey = GlobalKey<_PostsFeedState>();

  @override
  Widget build(BuildContext context) {
    return BasePage(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (!await requireLogin(context)) return;
          if (!context.mounted) return;
          final created = await context.pushNamed<bool>('post-create');
          if (created == true) _postsFeedKey.currentState?._reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Create'),
        backgroundColor: Theme.of(context).colorScheme.secondary,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                _quoteKey.currentState?._refresh() ?? Future<void>.value(),
                _announcementKey.currentState?._refresh() ??
                    Future<void>.value(),
                _postsFeedKey.currentState?._refresh() ?? Future<void>.value(),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              children: [
                RandomQuote(key: _quoteKey),
                const SizedBox(height: 8),
                LatestAnnouncement(key: _announcementKey),
                const SizedBox(height: 24),
                PostsFeed(key: _postsFeedKey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PostsFeed extends StatefulWidget {
  const PostsFeed({super.key});

  @override
  State<PostsFeed> createState() => _PostsFeedState();
}

class _PostsFeedState extends State<PostsFeed> {
  // The current endpoint returns the whole feed, so this is deliberately UI
  // paging. Keeping the rendered slice small avoids eagerly building every
  // rich post card until the user asks for more.
  static const _postsPerPage = 10;

  late final ApiClient _apiClient;
  late final PostsRepository _repository;
  late Future<List<Post>> _postsFuture;
  var _visiblePostCount = _postsPerPage;

  @override
  void initState() {
    super.initState();
    _apiClient = context.read<ApiClient>();
    _repository = PostsRepository(PostsApiService(_apiClient), _apiClient);
    _postsFuture = _repository.getPosts();
  }

  void _reload() => setState(() {
    _visiblePostCount = _postsPerPage;
    _postsFuture = _repository.getPosts();
  });

  Future<void> _refresh() async {
    _reload();
    try {
      await _postsFuture;
    } catch (_) {
      // The FutureBuilder presents the existing feed error state.
    }
  }

  void _loadMore(int totalPosts) => setState(() {
    _visiblePostCount = (_visiblePostCount + _postsPerPage)
        .clamp(0, totalPosts)
        .toInt();
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Post>>(
    future: _postsFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) {
        return _FeedError(onRetry: _reload);
      }

      final posts = snapshot.data ?? const <Post>[];
      if (posts.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: Text('No posts yet.')),
        );
      }
      final visiblePosts = posts.take(_visiblePostCount);
      final hasMorePosts = _visiblePostCount < posts.length;

      return Column(
        children: [
          for (final post in visiblePosts) ...[
            PostCard(
              post: post,
              onChanged: _reload,
              onVote: (voteValue) async {
                await _repository.votePost(post.id, voteValue);
              },
              onDelete: () async {
                await _repository.deletePost(post.id);
                if (mounted) _reload();
              },
            ),
            const SizedBox(height: 24),
          ],
          if (hasMorePosts)
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: OutlinedButton.icon(
                onPressed: () => _loadMore(posts.length),
                icon: const Icon(Icons.expand_more_rounded),
                label: Text(
                  'Load ${(_postsPerPage).clamp(0, posts.length - _visiblePostCount)} more posts',
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _FeedError extends StatelessWidget {
  const _FeedError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(
      child: Column(
        children: [
          const Text('Could not load posts.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class RandomQuote extends StatefulWidget {
  const RandomQuote({super.key});

  // yeah i wont make a factory for this, we only use this endpoint once
  static const String _quotesEndpoint = quotesApiUrl;

  @override
  State<RandomQuote> createState() => _RandomQuoteState();
}

class _RandomQuoteState extends State<RandomQuote> {
  late final ApiClient _quotesClient;
  late Future<Quote> _quoteFuture;

  @override
  void initState() {
    super.initState();
    _quotesClient = ApiClient(baseUri: Uri.parse(RandomQuote._quotesEndpoint));
    _quoteFuture = _loadQuote();
  }

  Future<Quote> _loadQuote() => QuotesRepository(
    QuotesApiService(_quotesClient),
    _quotesClient,
  ).getRandomQuote();

  Future<void> _refresh() async {
    final future = _loadQuote();
    setState(() => _quoteFuture = future);
    try {
      await future;
    } catch (_) {
      // Quote failures are intentionally hidden by the FutureBuilder.
    }
  }

  @override
  void dispose() {
    _quotesClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Quote>(
    future: _quoteFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) {
        // errors dont show up, pretend the quotes section didnt exist
        return const SizedBox.shrink();
      }

      final quote = snapshot.data;
      if (quote == null) return const SizedBox.shrink();
      return _QuoteView(quote: quote);
    },
  );
}

class _QuoteView extends StatelessWidget {
  const _QuoteView({required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      child: Column(
        children: [
          Text(
            '“${quote.quote}”',
            textAlign: TextAlign.center,
            style: textTheme.displaySmall?.copyWith(height: 1.3),
          ),
          const SizedBox(height: 8),
          Text('— ${quote.author}, ${quote.year}', style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class LatestAnnouncement extends StatefulWidget {
  const LatestAnnouncement({super.key});

  @override
  State<LatestAnnouncement> createState() => _LatestAnnouncementState();
}

class _LatestAnnouncementState extends State<LatestAnnouncement> {
  late Future<AnnouncementPage> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _announcementsFuture = _loadAnnouncement();
  }

  Future<AnnouncementPage> _loadAnnouncement() =>
      AnnouncementsRepository(context.read<ApiClient>())
          .list(sort: AnnouncementSort.newest, page: 1);

  Future<void> _refresh() async {
    final future = _loadAnnouncement();
    setState(() => _announcementsFuture = future);
    try {
      await future;
    } catch (_) {
      // Announcement failures are intentionally hidden by the FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AnnouncementPage>(
      future: _announcementsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.hasError ||
            snapshot.data?.results.isEmpty != false) {
          return const SizedBox.shrink();
        }

        final announcement = snapshot.data!.results.first;
        final textTheme = Theme.of(context).textTheme;
        return Card(
          child: InkWell(
            onTap: () => context.pushNamed(
              'announcement-detail',
              pathParameters: {'id': announcement.id},
            ),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LATEST ANNOUNCEMENTS',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.tertiary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              announcement.title,
                              style: textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              announcement.content,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.tertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            announcement.displayDate,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.tertiary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.tertiary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
