import 'package:flutter/material.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';

/// The community feed landing page. Its preview data will be replaced by the
/// posts state layer once the API is connected.
class Frontpage extends StatelessWidget {
  const Frontpage({super.key});

  static const _previewPosts = <PostData>[
    PostData(
      author: 'johnfigma',
      title: 'Lorem',
      content: 'ipsum dolor sit amet...',
      tags: ['minimalism', 'man'],
      voteCount: 24,
      commentCount: 6,
    ),
    PostData(
      author: 'enzo',
      title: 'i love you john',
      content: 'muah muah muah',
      tags: ['routine'],
      voteCount: -14132,
      commentCount: 2164,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BasePage(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        icon: const Icon(Icons.add),
        label: const Text('Create'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              const Quote(
                text: 'The ability to speak does not make you intelligent.',
                author: 'Qui-Gon Gym, to Jar Jar Weaks',
                year: 3124
              ),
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

class Quote extends StatelessWidget {
  const Quote({
    super.key, 
    required this.text, 
    required this.author,
    required this.year
  });

  final String text;
  final String author;
  final int year;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      child: Column(
        children: [
          Text(
            '“$text”',
            textAlign: TextAlign.center,
            style: textTheme.displaySmall?.copyWith(height: 1.3),
          ),
          const SizedBox(height: 8),
          Text('— $author, $year', style: textTheme.bodySmall),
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

class PostData {
  const PostData({
    required this.author,
    required this.title,
    required this.content,
    required this.tags,
    required this.voteCount,
    required this.commentCount,
  });

  final String author;
  final String title;
  final String content;
  final List<String> tags;
  final int voteCount;
  final int commentCount;
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});

  final PostData post;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.paperDim,
                    child: Text(
                      post.author.substring(0, 1).toUpperCase(),
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    post.author,
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.tertiary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'More options',
                    onPressed: () {},
                    icon: const Icon(Icons.more_vert_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(post.title, style: textTheme.headlineMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in post.tags)
                    Chip(
                      label: Text(tag),
                      labelStyle: textTheme.labelSmall?.copyWith(
                        color: AppColors.accent,
                      ),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.paperDim,
                      side: BorderSide.none,
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(post.content, style: textTheme.bodyMedium),
              const SizedBox(height: 10),
              Row(
                children: [
                  _VoteControl(count: post.voteCount),
                  const SizedBox(width: 12),
                  _PostAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: '${post.commentCount}',
                    onPressed: () {},
                  ),
                  const Spacer(),
                  _PostAction(
                    icon: Icons.link_rounded,
                    label: 'Share',
                    onPressed: () {},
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

class _VoteControl extends StatelessWidget {
  const _VoteControl({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.secondary, width: 1.5),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
          ),
          Text('$count'),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
        ],
      ),
    );
  }
}

class _PostAction extends StatelessWidget {
  const _PostAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 19),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.secondary,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }
}
