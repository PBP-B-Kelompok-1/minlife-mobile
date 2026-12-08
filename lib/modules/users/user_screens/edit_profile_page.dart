import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';

import '../models/user_models.dart';
import '../state/session_user.dart';
import '../user_services/users_api.dart';
import '../user_ui/ui_helpers.dart';
import '../user_ui/user_avatar.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _bio = TextEditingController();

  UserProfile? _profile;
  String? _loadError;
  Map<String, dynamic> _errors = {};
  bool _saving = false;
  bool _photoBusy = false;

  UsersApi get _api =>
      UsersApi(context.read<CookieRequest>(), context.read<ApiClient>());

  @override
  void initState() {
    super.initState();
    _load(fillForm: true);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _bio.dispose();
    super.dispose();
  }

  String? _fieldError(String name) {
    final value = _errors[name];
    return value is List && value.isNotEmpty ? value.join('\n') : null;
  }

  /// [fillForm] is only true on the first load, so a refresh after changing a
  /// photo or link does not wipe what the user is typing.
  Future<void> _load({bool fillForm = false}) async {
    try {
      final profile = await _api.me();
      if (!mounted) return;
      context.read<SessionUser>().setAvatarUrl(profile.avatarUrl);
      setState(() {
        _profile = profile;
        _loadError = null;
        if (fillForm) {
          var firstName = profile.firstName;
          var lastName = profile.lastName;
          final fullName = profile.fullName.trim();
          if (firstName.isEmpty && lastName.isEmpty && fullName.isNotEmpty) {
            final nameParts = fullName.split(RegExp(r'\s+'));
            firstName = nameParts.first;
            lastName = nameParts.skip(1).join(' ');
          }
          _firstName.text = firstName;
          _lastName.text = lastName;
          _bio.text = profile.bio;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = errorMessage(e));
    }
  }

  // ------------------------------------------------------------- profile

  Future<void> _save() async {
    final firstName = _firstName.text.trim();
    final lastName = _lastName.text.trim();
    final bio = _bio.text.trim();
    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      await _api.updateProfile(
        firstName: firstName,
        lastName: lastName,
        bio: bio,
      );
      if (!mounted) return;
      showSnack(context, 'Profile updated.');
      context.goNamed(
        'profile',
        queryParameters: {
          'refresh': DateTime.now().microsecondsSinceEpoch.toString(),
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = e.errors);
      if (e.errors.isEmpty) showSnack(context, e.message);
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --------------------------------------------------------------- photo

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
    );
    if (picked == null) return;

    setState(() => _photoBusy = true);
    try {
      final bytes = await picked.readAsBytes();
      await _api.uploadAvatar(
        bytes,
        picked.name.isEmpty ? 'avatar.png' : picked.name,
      );
      if (mounted) showSnack(context, 'Profile photo updated.');
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _photoBusy = true);
    try {
      await _api.removeAvatar();
      if (mounted) showSnack(context, 'Profile photo removed.');
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  // --------------------------------------------------------- social links

  Future<void> _deleteLink(SocialLink link) async {
    try {
      await _api.deleteSocialLink(link.id);
      if (mounted) showSnack(context, '${link.platformDisplay} link removed.');
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    }
  }

  /// Add a link (existing == null) or change the address of an existing one.
  Future<void> _linkDialog({SocialLink? existing}) async {
    final used = _profile!.socialLinks.map((l) => l.platform).toSet();
    final platforms = SocialPlatform.labels.keys
        .where(
          (key) =>
              existing != null ? key == existing.platform : !used.contains(key),
        )
        .toList();
    var platform = existing?.platform ?? platforms.first;
    final urlController = TextEditingController(text: existing?.url ?? '');
    String? error;
    var saving = false;
    var changed = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Add social link'
                : 'Edit ${existing.platformDisplay}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: platform,
                items: [
                  for (final key in platforms)
                    DropdownMenuItem(
                      value: key,
                      child: Text(SocialPlatform.labels[key]!),
                    ),
                ],
                onChanged: existing == null
                    ? (value) => setDialogState(() => platform = value!)
                    : null,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(labelText: 'URL', errorText: error),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        final url = urlController.text.trim();
                        if (existing == null) {
                          await _api.addSocialLink(platform, url);
                        } else {
                          await _api.updateSocialLink(existing.id, url);
                        }
                        changed = true;
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            saving = false;
                            error = errorMessage(e);
                          });
                        }
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (changed) await _load();
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return BasePage(body: _body());
  }

  Widget _body() {
    if (_loadError != null) {
      return ErrorView(
        message: _loadError!,
        onRetry: () => _load(fillForm: true),
      );
    }
    final profile = _profile;
    if (profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final textTheme = Theme.of(context).textTheme;
    final canAddLink =
        profile.socialLinks.length < SocialPlatform.labels.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('Edit profile', style: textTheme.displaySmall),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Profile picture', style: textTheme.headlineMedium),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        UserAvatar(
                          url: profile.avatarUrl,
                          username: profile.username,
                          radius: 40,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _photoBusy ? null : _pickPhoto,
                                icon: const Icon(Icons.photo_camera),
                                label: const Text('Choose photo'),
                              ),
                              if (profile.avatarUrl.isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: _photoBusy ? null : _removePhoto,
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Remove photo'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('JPG or PNG, up to 2 MB.', style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Personal details', style: textTheme.headlineMedium),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _firstName,
                      decoration: InputDecoration(
                        labelText: 'First name',
                        errorText: _fieldError('first_name'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _lastName,
                      decoration: InputDecoration(
                        labelText: 'Last name',
                        errorText: _fieldError('last_name'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _bio,
                      maxLength: 160,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Bio',
                        errorText: _fieldError('bio'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Social links', style: textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    if (profile.socialLinks.isEmpty)
                      const Text('No links yet.'),
                    for (final link in profile.socialLinks)
                      ListTile(
                        key: ValueKey(link.id),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          link.platformDisplay,
                          style: textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          link.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.edit,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              tooltip: 'Edit',
                              onPressed: () => _linkDialog(existing: link),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              tooltip: 'Remove',
                              onPressed: () => _deleteLink(link),
                            ),
                          ],
                        ),
                      ),
                    if (canAddLink)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () => _linkDialog(),
                          icon: const Icon(Icons.add),
                          label: const Text('Add social link'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
