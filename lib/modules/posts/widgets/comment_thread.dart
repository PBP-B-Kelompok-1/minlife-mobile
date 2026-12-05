import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_text_toolbar.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';

class PostComment {
  const PostComment({
    required this.author,
    required this.content,
    required this.voteCount,
    this.replies = const [],
  });

  final String author;
  final String content;
  final int voteCount;
  final List<PostComment> replies;
}

class CommentComposer extends StatefulWidget {
  const CommentComposer({super.key, this.isReply = false});

  final bool isReply;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final _controller = QuillController.basic();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PostAvatar(name: 'you', radius: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              children: [
                RichTextToolbar(
                  controller: _controller,
                  isComment: true,
                ),
                const SizedBox(height: 8),
                Container(
                  height: 120,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  child: QuillEditor.basic(
                    controller: _controller,
                    config: QuillEditorConfig(
                      placeholder: widget.isReply
                          ? 'Write a reply...'
                          : 'Join the conversation...',
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () {
                      _controller.document = Document();
                    },
                    icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                    label: const Text('Upload'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class CommentCard extends StatefulWidget {
  const CommentCard({super.key, required this.comment, this.isReply = false});

  final PostComment comment;
  final bool isReply;

  @override
  State<CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<CommentCard> {
  var _replying = false;

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PostAvatar(
                  name: comment.author,
                  radius: widget.isReply ? 18 : 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            comment.author,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: AppColors.tertiary),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.more_vert_rounded),
                          ),
                        ],
                      ),
                      Text(
                        comment.content,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          VoteControl(count: comment.voteCount),
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => _replying = !_replying),
                            icon: const Icon(Icons.reply_rounded, size: 18),
                            label: const Text('Reply'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_replying)
          const Padding(
            padding: EdgeInsets.only(left: 32, top: 12),
            child: CommentComposer(isReply: true),
          ),
        if (comment.replies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 32, top: 16),
            child: Column(
              children: [
                for (final reply in comment.replies) ...[
                  CommentCard(comment: reply, isReply: true),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
