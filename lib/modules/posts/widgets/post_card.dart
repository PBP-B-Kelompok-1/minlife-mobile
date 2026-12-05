import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post, this.onTap});

  final Post post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap:
            onTap ??
            () => context.pushNamed(
              'post-detail',
              pathParameters: {'postId': post.id},
            ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PostAvatar(name: post.username, radius: 14),
                  const SizedBox(width: 10),
                  Text(
                    post.username,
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
                      label: Text(tag.title),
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
                  VoteControl(count: post.voteCount),
                  const SizedBox(width: 12),
                  PostAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: '${post.commentCount}',
                    onPressed: () {},
                  ),
                  const Spacer(),
                  PostAction(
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

class PostAvatar extends StatelessWidget {
  const PostAvatar({super.key, required this.name, required this.radius});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: AppColors.paperDim,
    child: Text(
      name.substring(0, 1).toUpperCase(),
      style: TextStyle(
        color: AppColors.accent,
        fontWeight: FontWeight.bold,
        fontSize: radius,
      ),
    ),
  );
}

class VoteControl extends StatelessWidget {
  const VoteControl({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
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

class PostAction extends StatelessWidget {
  const PostAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 19),
    label: Text(label),
    style: TextButton.styleFrom(
      foregroundColor: AppColors.secondary,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
  );
}
