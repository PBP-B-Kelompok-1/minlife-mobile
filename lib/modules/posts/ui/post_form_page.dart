import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/posts/data/posts_api_service.dart';
import 'package:minlife_mobile/modules/posts/data/posts_repository.dart';
import 'package:minlife_mobile/modules/posts/models/post.dart';
import 'package:minlife_mobile/modules/posts/models/tag.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_content.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_text_toolbar.dart';
import 'package:provider/provider.dart';

class PostFormPage extends StatefulWidget {
  const PostFormPage({super.key, this.isEditing = false, this.postId});

  final bool isEditing;
  final String? postId;

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = QuillController.basic();
  final _selectedTagIds = <String>{};
  final _tagTitles = <String, String>{};

  late final PostsRepository _repository;
  late Future<void> _initialization;
  late Future<List<Tag>> _availableTags;
  Post? _post;
  bool _contentError = false;
  bool _isLoadingPost = false;
  bool _contentChanged = false;
  bool _submitting = false;
  String? _submitError;
  Uint8List? _challengeImageBytes;
  String? _challengeImageFilename;

  @override
  void initState() {
    super.initState();
    final apiClient = context.read<ApiClient>();
    _repository = PostsRepository(PostsApiService(apiClient), apiClient);
    _contentController.addListener(_onContentChanged);
    _initialization = _loadPost();
    _availableTags = _loadAvailableTags();
  }

  Future<void> _loadPost() async {
    if (!widget.isEditing) return;
    final postId = widget.postId;
    if (postId == null) {
      throw ArgumentError('A post ID is required to edit a post.');
    }

    final post = await _repository.getPost(postId);
    _post = post;
    _titleController.text = post.title;
    _selectedTagIds
      ..clear()
      ..addAll(post.tags.map((tag) => tag.id));
    _tagTitles.addEntries(post.tags.map((tag) => MapEntry(tag.id, tag.title)));
    _isLoadingPost = true;
    _contentController.document = quillDocumentFromHtml(post.content);
    _isLoadingPost = false;
    _contentChanged = false;
  }

  Future<List<Tag>> _loadAvailableTags() async {
    final tags = await _repository.getTags();
    _tagTitles.addEntries(tags.map((tag) => MapEntry(tag.id, tag.title)));
    return tags;
  }

  void _onContentChanged() {
    if (_isLoadingPost) return;
    _contentChanged = true;
    if (_contentError &&
        _contentController.document.toPlainText().trim().isNotEmpty) {
      setState(() => _contentError = false);
    }
  }

  @override
  void dispose() {
    _contentController.removeListener(_onContentChanged);
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _retryLoading() {
    setState(() {
      _initialization = _loadPost();
      _availableTags = _loadAvailableTags();
    });
  }

  Future<void> _submit() async {
    final hasContent = _contentController.document
        .toPlainText()
        .trim()
        .isNotEmpty;
    setState(() {
      _contentError = !hasContent;
      _submitError = null;
    });
    if (!_formKey.currentState!.validate() || !hasContent) return;

    if (_selectedTagIds.any((id) => _isWeeklyChallenge(_tagTitle(id))) &&
        _post?.challengeImageUrl == null &&
        _challengeImageBytes == null) {
      setState(
        () =>
            _submitError = 'Weekly Challenge posts require a challenge image.',
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final content = !_contentChanged && _post != null
          ? _post!.content
          : quillDocumentToHtml(_contentController.document);
      if (widget.isEditing) {
        await _repository.updatePost(
          postId: widget.postId!,
          title: _titleController.text.trim(),
          content: content,
          tagIds: _selectedTagIds.toList(),
          challengeImageBytes: _challengeImageBytes,
          challengeImageFilename: _challengeImageFilename,
        );
      } else {
        await _repository.createPost(
          title: _titleController.text.trim(),
          content: content,
          tagIds: _selectedTagIds.toList(),
          challengeImageBytes: _challengeImageBytes,
          challengeImageFilename: _challengeImageFilename,
        );
      }
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) setState(() => _submitError = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _tagTitle(String id) {
    final currentTags = _post?.tags ?? const <Tag>[];
    for (final tag in currentTags) {
      if (tag.id == id) return tag.title;
    }
    return _tagTitles[id] ?? '';
  }

  bool _isWeeklyChallenge(String title) =>
      title.toLowerCase() == 'weekly challenge';

  Future<void> _pickChallengeImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _challengeImageBytes = bytes;
      _challengeImageFilename = picked.name.isEmpty
          ? 'challenge-image.jpg'
          : picked.name;
      _submitError = null;
    });
  }

  @override
  Widget build(BuildContext context) => BasePage(
    body: FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Could not load this post: ${snapshot.error}'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _retryLoading,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        return _buildForm();
      },
    ),
  );

  Widget _buildForm() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 800),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isEditing ? 'Edit post' : 'Make a new post',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    if (widget.isEditing) ...[
                      const SizedBox(height: 8),
                      Text(
                        'The Weekly Challenge tag cannot be added or removed after a post is created.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'Title',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _titleController,
                      maxLength: 255,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Give your post a title',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'A title is required.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Tags',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<List<Tag>>(
                      future: _availableTags,
                      builder: (context, snapshot) {
                        final tagsById = <String, Tag>{
                          for (final tag in _post?.tags ?? const <Tag>[])
                            tag.id: tag,
                          for (final tag in snapshot.data ?? const <Tag>[])
                            tag.id: tag,
                        };
                        if (snapshot.connectionState != ConnectionState.done &&
                            tagsById.isEmpty) {
                          return const LinearProgressIndicator();
                        }
                        if (snapshot.hasError && tagsById.isEmpty) {
                          return Text(
                            'Could not load tags. Posts can still be submitted without tags.',
                            style: Theme.of(context).textTheme.bodySmall,
                          );
                        }
                        final tags = tagsById.values.toList()
                          ..sort(
                            (first, second) =>
                                first.title.compareTo(second.title),
                          );
                        if (tags.isEmpty) {
                          return Text(
                            'No tag options are available yet.',
                            style: Theme.of(context).textTheme.bodySmall,
                          );
                        }
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in tags)
                              FilterChip(
                                label: Text(tag.title),
                                selected: _selectedTagIds.contains(tag.id),
                                onSelected:
                                    widget.isEditing &&
                                        _isWeeklyChallenge(tag.title)
                                    ? null
                                    : (selected) => setState(
                                        () => selected
                                            ? _selectedTagIds.add(tag.id)
                                            : _selectedTagIds.remove(tag.id),
                                      ),
                              ),
                          ],
                        );
                      },
                    ),
                    if (_selectedTagIds.any(
                      (id) => _isWeeklyChallenge(_tagTitle(id)),
                    )) ...[
                      const SizedBox(height: 12),
                      Text(
                        _post?.challengeImageUrl == null &&
                                _challengeImageBytes == null
                            ? 'Weekly Challenge posts require a challenge image.'
                            : 'Challenge image attached.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _pickChallengeImage,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          _challengeImageBytes == null &&
                                  _post?.challengeImageUrl == null
                              ? 'Choose challenge image'
                              : 'Replace challenge image',
                        ),
                      ),
                      if (_challengeImageBytes != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            _challengeImageBytes!,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ] else if (_post?.challengeImageUrl
                          case final imageUrl?) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            imageUrl,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),
                    Text(
                      'Content',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    RichTextToolbar(controller: _contentController),
                    const SizedBox(height: 8),
                    Container(
                      height: 220,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _contentError
                              ? Theme.of(context).colorScheme.error
                              : Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: QuillEditor.basic(
                        controller: _contentController,
                        config: const QuillEditorConfig(
                          placeholder: 'What would you like to share?',
                          padding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    if (_contentError) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Content is required.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    if (_submitError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _submitError!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    LayoutBuilder(
                      builder: (context, constraints) =>
                          constraints.maxWidth < 420
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _actions(context),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: _actions(context),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  List<Widget> _actions(BuildContext context) => [
    OutlinedButton(
      onPressed: _submitting ? null : () => Navigator.maybePop(context),
      child: const Text('Cancel'),
    ),
    const SizedBox(width: 12, height: 12),
    FilledButton(
      onPressed: _submitting ? null : _submit,
      child: _submitting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(widget.isEditing ? 'Save changes' : 'Publish'),
    ),
  ];
}
