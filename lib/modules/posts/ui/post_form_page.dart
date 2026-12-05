import 'package:flutter/material.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/posts/widgets/rich_text_toolbar.dart';

class PostFormPage extends StatefulWidget {
  const PostFormPage({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _tags = <String>{};
  // TODO: use real api ones once ready
  static const _availableTags = [
    'minimalism',
    'home',
    'routine',
    'mindfulness',
    'weekly challenge',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _titleController.text = 'Finding room to breathe';
      _contentController.text = 'I cleared one small shelf today. It is surprising how much calmer a room can feel when there is space for the things I use every day.';
      _tags.addAll(['minimalism', 'home']);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isChallenge = _tags.contains('weekly challenge');
    return BasePage(
      appBar: BaseAppBar(),
      body: Center(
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
                        Row(
                          children: [
                            Text(
                              'Content',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(rich text editor goes here)',
                              // yeah TODO: flutter_quill
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const RichTextToolbar(),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _contentController,
                          minLines: 8,
                          maxLines: 14,
                          textCapitalization: TextCapitalization.sentences,
                          keyboardType: TextInputType.multiline,
                          decoration: const InputDecoration(
                            hintText: 'What would you like to share?',
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Tags',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in _availableTags)
                              FilterChip(
                                label: Text(tag),
                                selected: _tags.contains(tag),
                                onSelected:
                                    widget.isEditing &&
                                        tag == 'weekly challenge'
                                    ? null
                                    : (selected) => setState(
                                        () => selected
                                            ? _tags.add(tag)
                                            : _tags.remove(tag),
                                      ),
                              ),
                          ],
                        ),
                        if (isChallenge) ...[
                          const SizedBox(height: 20),
                          Text(
                            'Challenge image',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.upload_file_rounded),
                            label: const Text('Choose image'),
                          ),
                        ],
                        const SizedBox(height: 28),
                        LayoutBuilder(
                          builder: (context, constraints) =>
                              constraints.maxWidth < 420
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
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
      ),
    );
  }

  List<Widget> _actions(BuildContext context) => [
    OutlinedButton(
      onPressed: () => Navigator.maybePop(context),
      child: const Text('Cancel'),
    ),
    const SizedBox(width: 12, height: 12),
    FilledButton(
      onPressed: () {
        if (_formKey.currentState!.validate()) Navigator.maybePop(context);
      },
      child: Text(widget.isEditing ? 'Save changes' : 'Upload'),
    ),
  ];
}
