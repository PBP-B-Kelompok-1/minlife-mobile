import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/posts/models/comment.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_text_toolbar.dart';
import 'package:minlife_mobile/modules/posts/widgets/post_card.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_content.dart';
import 'package:minlife_mobile/modules/users/user_ui/login_guard.dart';
import 'package:minlife_mobile/modules/users/user_ui/user_avatar.dart';

class CommentComposer extends StatefulWidget {
  const CommentComposer({
    super.key,
    required this.onSubmit,
    this.isReply = false,
  });

  final Future<void> Function(String content) onSubmit;
  final bool isReply;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final _controller = QuillController.basic();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final plainText = _controller.document.toPlainText().trim();
    if (plainText.isEmpty) {
      setState(() => _error = 'A comment is required.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(quillDocumentToHtml(_controller.document));
      if (mounted) _controller.document = Document();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
                RichTextToolbar(controller: _controller, isComment: true),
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
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(widget.isReply ? 'Reply' : 'Comment'),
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
  const CommentCard({
    super.key,
    required this.comment,
    required this.onReplySubmitted,
    this.isReply = false,
  });

  final Comment comment;
  final Future<void> Function(String commentId, String content)
  onReplySubmitted;
  final bool isReply;

  @override
  State<CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<CommentCard> {
  var _replying = false;

  Future<void> _submitReply(String content) async {
    await widget.onReplySubmitted(widget.comment.id, content);
    if (mounted) setState(() => _replying = false);
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    final userId = comment.userId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 8.0,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: userId == null
                          ? null
                          : () => context.pushNamed(
                              'user-profile',
                              pathParameters: {'userId': userId},
                            ),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      child: UserAvatar(
                        url: comment.avatarUrl ?? '',
                        username: comment.username,
                        radius: widget.isReply ? 18 : 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: userId == null
                                    ? null
                                    : () => context.pushNamed(
                                        'user-profile',
                                        pathParameters: {'userId': userId},
                                      ),
                                child: Text(
                                  comment.username,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(color: AppColors.tertiary),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () {},
                                icon: const Icon(Icons.more_vert_rounded),
                              ),
                            ],
                          ),
                          RichContent(html: comment.content),
                        ],
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    VoteControl(count: comment.voteCount),
                    TextButton.icon(
                      onPressed: () async {
                        if (!_replying && !await requireLogin(context)) {
                          return;
                        }
                        if (mounted) {
                          setState(() => _replying = !_replying);
                        }
                      },
                      icon: const Icon(Icons.reply_rounded, size: 18),
                      label: const Text('Reply'),
                    ),
                  ],
                ),
              ]
            )
          ),
        ),
        if (_replying)
          Padding(
            padding: const EdgeInsets.only(left: 32, top: 12),
            child: CommentComposer(isReply: true, onSubmit: _submitReply),
          ),
        if (comment.replies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 32, top: 16),
            child: Column(
              children: [
                for (final reply in comment.replies) ...[
                  CommentCard(
                    comment: reply,
                    isReply: true,
                    onReplySubmitted: widget.onReplySubmitted,
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
