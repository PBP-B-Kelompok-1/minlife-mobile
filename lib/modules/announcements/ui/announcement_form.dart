import 'package:flutter/material.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcement_widgets.dart';

class AnnouncementForm extends StatefulWidget {
  const AnnouncementForm({super.key, required this.repository, this.existing});

  final AnnouncementsRepository repository;
  final Announcement? existing;

  @override
  State<AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<AnnouncementForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _content = TextEditingController(text: widget.existing?.content);
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final title = _title.text.trim();
      final content = _content.text.trim();
      final id = widget.existing?.id;
      if (id == null) {
        await widget.repository.create(title, content);
      } else {
        await widget.repository.update(id, title, content);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = announcementErrorMessage(error);
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_saving,
      child: AnnouncementScaffold(
        form: true,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: AutofillGroup(
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          editing ? 'Edit announcement' : 'New announcement',
                          style: text.displayLarge?.copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 20),
                        Text('Title', style: text.bodyLarge),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _title,
                          enabled: !_saving,
                          textInputAction: TextInputAction.next,
                          maxLength: 255,
                          decoration: const InputDecoration(
                            hintText: 'Enter a title',
                            counterText: '',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter a title.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text('Content', style: text.bodyLarge),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _content,
                          enabled: !_saving,
                          minLines: 12,
                          maxLines: 18,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            hintText: 'Write your update',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter announcement content.'
                              : null,
                        ),
                        if (_error case final error?)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              error,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),
                        FilledButton(
                          style: announcementActionStyle,
                          onPressed: _saving ? null : _save,
                          child: Text(
                            _saving
                                ? 'Saving…'
                                : editing
                                ? 'Save changes'
                                : 'Post announcement',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          style: announcementActionStyle,
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
