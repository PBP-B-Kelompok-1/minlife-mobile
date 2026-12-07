import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/posts/data/quotes_repository.dart';
import 'package:minlife_mobile/modules/posts/data/quotes_api_service.dart';
import 'package:minlife_mobile/modules/posts/models/quote.dart';

/// The community feed landing page. Its preview data will be replaced by the
/// posts state layer once the API is connected.
class Frontpage extends StatelessWidget {
  const Frontpage({super.key});

  static final _previewPosts = <Post>[
    Post(
      id: 'a6e247d5-8793-4fee-9282-61c235a93025',
      userId: '563b8a95-4d72-4d1e-b6d3-f578561cd049',
      username: 'johnfigma',
      avatarUrl: null,
      title: 'Lorem',
      content: 'ipsum dolor sit amet...',
      tags: const [
        PostTag(
          id: '41835bd8-7cb3-42f8-afdf-12fa55f8830f',
          title: 'minimalism',
        ),
        PostTag(id: '2ba062e0-1b99-4c9b-96db-7c027c730b5f', title: 'man'),
      ],
      voteCount: 24,
      userVoteValue: 0,
      commentCount: 6,
      challengeImageUrl: null,
      createdAt: DateTime.utc(2026, 12, 4),
      updatedAt: null,
      canUpdate: true,
      canDelete: true,
    ),
    Post(
      id: '1fda9197-9e0d-42c4-b2ed-5d5d4c8607d7',
      userId: '1c788fff-ec9a-4bde-b469-a0ae658b0b8b',
      username: 'enzo',
      avatarUrl: null,
      title: 'i love you john',
      content: 'muah muah muah',
      tags: const [
        PostTag(id: '4afbf054-5214-4c4d-b39f-f75789bea6c4', title: 'routine'),
      ],
      voteCount: -14132,
      userVoteValue: 0,
      commentCount: 2164,
      challengeImageUrl: null,
      createdAt: DateTime.utc(2026, 12, 3),
      updatedAt: null,
      canUpdate: false,
      canDelete: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BasePage(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('post-create'),
        icon: const Icon(Icons.add),
        label: const Text('Create'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            children: [
              const RandomQuote(),
              const SizedBox(height: 8),
              const LatestAnnouncement(
                title: 'Welcome to Minlife Community',
                message: 'Share small, thoughtful steps toward a more intentional life.',
                date: '4 Dec 2026',
              ),
              const SizedBox(height: 24),
              for (final post in _previewPosts) ...[
                PostCard(post: post),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RandomQuote extends StatefulWidget {
  const RandomQuote({super.key});

  // yeah i wont make a factory for this, we only use this endpoint once
  static const String _quotesEndpoint = String.fromEnvironment(
    'API_QUOTES_URL',
    defaultValue: 'https://jovan-finesta-minimalist-quotes-api.pws.cs.ui.ac.id/',
  );

  @override
  State<RandomQuote> createState() => _RandomQuoteState();
}

class _RandomQuoteState extends State<RandomQuote> {
  late final ApiClient _quotesClient;
  late final Future<Quote> _quoteFuture;

  @override
  void initState() {
    super.initState();
    _quotesClient = ApiClient(
      baseUri: Uri.parse(RandomQuote._quotesEndpoint),
    );
    _quoteFuture = QuotesRepository(
      QuotesApiService(_quotesClient),
      _quotesClient,
    ).getRandomQuote();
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

class LatestAnnouncement extends StatelessWidget {
  const LatestAnnouncement({
    super.key,
    required this.title,
    required this.message,
    required this.date,
  });

  final String title;
  final String message;
  final String date;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: () {},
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
                        Text(title, style: textTheme.headlineSmall),
                        const SizedBox(height: 3),
                        Text(
                          message,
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
                        date,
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
  }
}
