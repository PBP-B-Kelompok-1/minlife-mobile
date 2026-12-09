import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_content.dart';
import 'package:minlife_mobile/modules/users/user_ui/login_guard.dart';
import 'package:minlife_mobile/modules/users/user_ui/user_avatar.dart';

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onTap,
    required this.onDelete,
    this.onChanged,
    this.onVote,
    this.isTappable = true,
  });

  final Post post;
  final VoidCallback? onTap;
  final Future<void> Function() onDelete;
  final VoidCallback? onChanged;
  final Future<void> Function(int voteValue)? onVote;
  final bool isTappable;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: isTappable
            ? onTap ??
                  () => context.pushNamed(
                    'post-detail',
                    pathParameters: {'postId': post.id},
                  )
            : null,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pushNamed(
                      'user-profile',
                      pathParameters: {'userId': post.userId},
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        UserAvatar(
                          url: post.avatarUrl ?? '',
                          username: post.username,
                          radius: 14,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          post.username,
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.tertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<_PostAction>(
                    tooltip: 'More post actions',
                    icon: const Icon(Icons.more_vert_rounded),
                    iconSize: 24,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    position: PopupMenuPosition.under,
                    onSelected: (action) => _handleAction(context, action),
                    itemBuilder: (context) => [
                      PopupMenuItem<_PostAction>(
                        value: _PostAction.update,
                        enabled: post.canUpdate,
                        child: const Row(
                          children: [
                            Icon(Icons.edit_outlined),
                            SizedBox(width: 12),
                            Text('Update'),
                          ],
                        ),
                      ),
                      PopupMenuItem<_PostAction>(
                        value: _PostAction.delete,
                        enabled: post.canDelete,
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: post.canDelete
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Delete',
                              style: TextStyle(
                                color: post.canDelete
                                    ? Theme.of(context).colorScheme.error
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
                        color: AppColors.inkLight,
                      ),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.secondary,
                      side: BorderSide.none,
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
              if (post.challengeImageUrl case final imageUrl?) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child:
                            const ColoredBox(
                              color: AppColors.paperDim,
                              child: Center(
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              RichContent(html: post.content),
              const SizedBox(height: 10),
              Row(
                children: [
                  VoteControl(
                    count: post.voteCount,
                    userVoteValue: post.userVoteValue,
                    onVote: onVote,
                  ),
                  const SizedBox(width: 12),
                  PostAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: '${post.commentCount}',
                    onPressed: () => context.pushNamed(
                      'post-detail',
                      pathParameters: {'postId': post.id},
                    ),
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

  Future<void> _handleAction(BuildContext context, _PostAction action) async {
    if (action == _PostAction.update) {
      final updated = await context.pushNamed<bool>(
        'post-edit',
        pathParameters: {'postId': post.id},
      );
      if (updated == true) onChanged?.call();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this post?'),
        content: const Text(
          'This will permanently delete the post and all of its comments.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await onDelete();
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete post: $error')),
        );
      }
    }
  }
}

enum _PostAction { update, delete }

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

class VoteControl extends StatefulWidget {
  const VoteControl({
    super.key,
    required this.count,
    this.userVoteValue = 0,
    this.onVote,
  });

  final int count;
  final int userVoteValue;
  final Future<void> Function(int voteValue)? onVote;

  @override
  State<VoteControl> createState() => _VoteControlState();
}

class _VoteControlState extends State<VoteControl> {
  late int _count;
  late int _userVoteValue;
  bool _voting = false;

  @override
  void initState() {
    super.initState();
    _count = widget.count;
    _userVoteValue = widget.userVoteValue;
  }

  @override
  void didUpdateWidget(covariant VoteControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count ||
        oldWidget.userVoteValue != widget.userVoteValue) {
      _count = widget.count;
      _userVoteValue = widget.userVoteValue;
    }
  }

  Future<void> _vote(int voteValue) async {
    if (_voting || widget.onVote == null) return;
    if (!await requireLogin(context)) return;

    final previousVote = _userVoteValue;
    final nextVote = previousVote == voteValue ? 0 : voteValue;
    setState(() {
      _voting = true;
      _count = _count - previousVote + nextVote;
      _userVoteValue = nextVote;
    });

    try {
      await widget.onVote!(voteValue);
    } catch (_) {
      if (mounted) {
        setState(() {
          _count = widget.count;
          _userVoteValue = widget.userVoteValue;
        });
      }
    } finally {
      if (mounted) setState(() => _voting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final upvoted = _userVoteValue == 1;
    final downvoted = _userVoteValue == -1;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.secondary, width: 1.5),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Upvote',
            onPressed: _voting || widget.onVote == null
                ? null
                : () => _vote(1),
            icon: Icon(
              Icons.keyboard_arrow_up_rounded,
              color: upvoted ? AppColors.success : null,
            ),
          ),
          Text('$_count'),
          IconButton(
            tooltip: 'Downvote',
            onPressed: _voting || widget.onVote == null
                ? null
                : () => _vote(-1),
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: downvoted ? AppColors.danger : null,
            ),
          ),
        ],
      ),
    );
  }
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
