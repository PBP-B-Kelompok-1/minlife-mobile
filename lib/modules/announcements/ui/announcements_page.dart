import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_push.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_session.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcement_form.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcement_widgets.dart';

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({
    super.key,
    required this.repository,
    this.session,
    this.sharedAccount = false,
  });

  final AnnouncementsRepository repository;
  final AnnouncementSession? session;
  final bool sharedAccount;

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  int _page = 1;
  String _query = '';
  AnnouncementSort _sort = AnnouncementSort.newest;
  String? _expandedId;
  Future<Announcement>? _details;
  late Future<AnnouncementPage> _list;
  Future<AnnouncementCapabilities>? _access;
  bool _deleting = false;
  bool _notificationsEnabled = false;
  bool _changingNotifications = false;

  @override
  void initState() {
    super.initState();
    _list = _load();
    if (widget.session != null) _access = _loadAccess();
  }

  @override
  void didUpdateWidget(covariant AnnouncementsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.session != oldWidget.session) {
      _notificationsEnabled = false;
      _access = widget.session == null ? null : _loadAccess();
    }
  }

  Future<AnnouncementCapabilities> _loadAccess() async {
    final session = widget.session!;
    final repository = widget.repository;
    await session.restore();
    if (!session.loggedIn || !session.canLoadCapabilities) {
      return const AnnouncementCapabilities();
    }
    final accountId = session.accountId;
    final push = AnnouncementPush.instance;
    final notificationsEnabled =
        accountId != null &&
        push != null &&
        await push.isSubscribed(repository, accountId);
    if (mounted && identical(widget.session, session)) {
      _notificationsEnabled = notificationsEnabled;
    }
    return repository.capabilities();
  }

  void _reloadAccess() {
    final access = _loadAccess();
    setState(() {
      _access = access;
    });
  }

  Future<void> _refresh() async {
    if (widget.session != null) _reloadAccess();
    await _reload();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signIn() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _SignInDialog(session: widget.session!),
    );
    if (result == true && mounted) _reloadAccess();
  }

  Future<void> _signOut() async {
    if (_changingNotifications) return;
    setState(() => _changingNotifications = true);
    try {
      await widget.session!.signOut();
      if (mounted) _reloadAccess();
    } catch (error) {
      if (mounted) _showMessage(announcementErrorMessage(error));
    } finally {
      if (mounted) setState(() => _changingNotifications = false);
    }
  }

  Future<void> _toggleNotifications() async {
    final push = AnnouncementPush.instance;
    final accountId = widget.session?.accountId;
    if (_changingNotifications || push == null || accountId == null) return;
    final enable = !_notificationsEnabled;
    setState(() => _changingNotifications = true);
    try {
      if (enable) {
        await push.enable(widget.repository, accountId);
      } else {
        await push.disable(widget.repository, accountId);
      }
      if (!mounted) return;
      setState(() => _notificationsEnabled = enable);
      _showMessage(
        _notificationsEnabled
            ? 'Notifications enabled.'
            : 'Notifications disabled.',
      );
    } catch (error) {
      if (mounted) {
        _showMessage(switch (error) {
          AnnouncementPushException(:final message) => message,
          ApiException(:final message) => message,
          _ => 'Could not update notifications. Please try again.',
        });
      }
    } finally {
      if (mounted) setState(() => _changingNotifications = false);
    }
  }

  Future<void> _openForm([Announcement? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AnnouncementForm(repository: widget.repository, existing: existing),
      ),
    );
    if (saved != true || !mounted) return;
    if (existing == null) {
      _search.clear();
      _sort = AnnouncementSort.newest;
    }
    _showMessage(
      existing == null
          ? 'Announcement posted successfully.'
          : 'Announcement updated.',
    );
    await _reload(page: existing == null ? 1 : null);
  }

  Future<void> _delete(Announcement item) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: Text('“${item.title}” will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _deleting) return;
    setState(() => _deleting = true);
    try {
      await widget.repository.delete(item.id);
      if (!mounted) return;
      _showMessage('Announcement deleted.');
      await _reload(page: 1);
    } catch (error) {
      if (mounted) _showMessage(announcementErrorMessage(error));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _accountActions(AnnouncementCapabilities access) {
    final session = widget.session;
    if (session == null) return const SizedBox.shrink();
    final pushAvailable = AnnouncementPush.instance != null;
    final showNotifications =
        session.accountId != null && (pushAvailable || kIsWeb);
    final actionStyle = announcementActionStyle.copyWith(
      minimumSize: const WidgetStatePropertyAll(Size(0, 59)),
      visualDensity: VisualDensity.standard,
    );
    final notificationButton = showNotifications
        ? OutlinedButton(
            style: actionStyle,
            onPressed: pushAvailable && !_changingNotifications
                ? _toggleNotifications
                : null,
            child: Text(
              _notificationsEnabled
                  ? 'Disable Notifications'
                  : 'Enable Notifications',
            ),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (access.canCreate || notificationButton != null) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              const horizontalGap = 12.0;
              final sideBySide =
                  constraints.maxWidth >= 600 &&
                  MediaQuery.textScalerOf(context).scale(18) <= 24;
              final buttonWidth = sideBySide
                  ? (constraints.maxWidth - horizontalGap) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: horizontalGap,
                runSpacing: 11,
                children: [
                  if (access.canCreate)
                    SizedBox(
                      width: buttonWidth,
                      child: FilledButton(
                        style: actionStyle,
                        onPressed: _openForm,
                        child: const Text('Add Announcement'),
                      ),
                    ),
                  if (notificationButton != null)
                    SizedBox(
                      width: buttonWidth,
                      child: pushAvailable
                          ? notificationButton
                          : Tooltip(
                              message: 'Push notifications are available on Android.',
                              child: notificationButton,
                            ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
        ],
        if (!widget.sharedAccount && !session.loggedIn)
          TextButton(onPressed: _signIn, child: const Text('Sign in')),
        if (session.loggedIn && !widget.sharedAccount)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _changingNotifications ? null : _signOut,
              child: const Text('Sign out'),
            ),
          ),
      ],
    );
  }

  Future<AnnouncementPage> _load() =>
      widget.repository.list(query: _query, sort: _sort, page: _page);

  Future<void> _reload({int? page}) async {
    if (page != null) _debounce?.cancel();
    setState(() {
      if (_query != _search.text.trim()) {
        _query = _search.text.trim();
        _page = 1;
      } else if (page != null) {
        _page = page;
      }
      _expandedId = null;
      _details = null;
      _list = _load();
    });
    try {
      await _list;
    } on Object {
      // The FutureBuilder renders the failure and retry action.
    }
    if (mounted && page != null && _scroll.hasClients) _scroll.jumpTo(0);
  }

  void _toggle(String id) {
    setState(() {
      _expandedId = _expandedId == id ? null : id;
      _details = _expandedId == null ? null : widget.repository.detail(id);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AnnouncementCapabilities>(
    future: _access,
    builder: (context, access) => _buildPage(
      widget.session?.loggedIn == true &&
              access.connectionState == ConnectionState.done
          ? access.data ?? const AnnouncementCapabilities()
          : const AnnouncementCapabilities(),
      access.error,
    ),
  );

  Widget _buildPage(AnnouncementCapabilities access, Object? accessError) =>
      AnnouncementScaffold(
        child: FutureBuilder<AnnouncementPage>(
          future: _list,
          builder: (context, snapshot) {
            final page = snapshot.connectionState == ConnectionState.done
                ? snapshot.data
                : null;
            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: CustomScrollView(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                          sliver: SliverList.list(
                            children: [
                              const AnnouncementHeading(),
                              const SizedBox(height: 14),
                              if (accessError != null)
                                AnnouncementError(
                                  accessError,
                                  onRetry: _reloadAccess,
                                ),
                              if (accessError == null && _access != null)
                                _accountActions(access),
                              _filters(),
                            ],
                          ),
                        ),
                        _results(access, snapshot),
                      ],
                    ),
                  ),
                ),
                if (page != null && (page.hasPrevious || page.hasNext))
                  _pagination(page),
              ],
            );
          },
        ),
      );

  Widget _filters() {
    const sortWidth = 146.0;
    final search = TextField(
      controller: _search,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search announcements',
        prefixIcon: const Icon(Icons.search, size: 20),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _search,
          builder: (context, value, child) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    _search.clear();
                    _reload(page: 1);
                  },
                  icon: const Icon(Icons.clear, size: 18),
                ),
        ),
        suffixIconConstraints: const BoxConstraints(),
      ),
      onSubmitted: (_) => _reload(page: 1),
      onChanged: (_) {
        _debounce?.cancel();
        _debounce = Timer(
          const Duration(milliseconds: 300),
          () => _reload(page: 1),
        );
      },
    );
    final sort = SizedBox(
      width: sortWidth,
      child: Semantics(
        label: 'Sort announcements',
        child: DropdownButtonFormField<AnnouncementSort>(
          key: ValueKey(_sort),
          initialValue: _sort,
          isExpanded: true,
          items: const [
            DropdownMenuItem(
              value: AnnouncementSort.newest,
              child: Text('Newest first'),
            ),
            DropdownMenuItem(
              value: AnnouncementSort.oldest,
              child: Text('Oldest first'),
            ),
          ],
          onChanged: (sort) {
            if (sort == null || sort == _sort) return;
            _sort = sort;
            _reload(page: 1);
          },
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledText = MediaQuery.textScalerOf(context).scale(14);
        if (constraints.maxWidth >= 350 && scaledText <= 16) {
          return Row(
            children: [
              Expanded(child: search),
              const SizedBox(width: 12),
              sort,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            search,
            const SizedBox(height: 12),
            Align(alignment: AlignmentDirectional.centerEnd, child: sort),
          ],
        );
      },
    );
  }

  Widget _results(
    AnnouncementCapabilities access,
    AsyncSnapshot<AnnouncementPage> snapshot,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      final pageMissing =
          _page > 1 && error is ApiException && error.statusCode == 404;
      return SliverToBoxAdapter(
        child: AnnouncementError(
          error,
          onRetry: () => _reload(page: pageMissing ? 1 : null),
        ),
      );
    }
    final page = snapshot.requireData;
    if (page.results.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _query.isEmpty
                  ? 'No announcements yet.'
                  : 'No matching announcements.',
            ),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      sliver: SliverList.builder(
        itemCount: page.results.length,
        itemBuilder: (context, index) {
          final item = page.results[index];
          return Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.only(bottom: 14),
            child: AnnouncementCard(
              announcement: item,
              onToggle: () => _toggle(item.id),
              details: _expandedId == item.id
                  ? _expandedDetails(item.id, access)
                  : null,
            ),
          );
        },
      ),
    );
  }

  Widget _expandedDetails(String id, AnnouncementCapabilities access) =>
      FutureBuilder<Announcement>(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return AnnouncementError(
              snapshot.error,
              onRetry: () {
                final details = widget.repository.detail(id);
                setState(() {
                  _details = details;
                });
              },
            );
          }
          final detail = snapshot.requireData;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(detail.content),
              if (access.canChange || access.canDelete)
                Wrap(
                  spacing: 8,
                  children: [
                    if (access.canChange)
                      TextButton(
                        onPressed: _deleting ? null : () => _openForm(detail),
                        child: const Text('Edit'),
                      ),
                    if (access.canDelete)
                      TextButton(
                        onPressed: _deleting ? null : () => _delete(detail),
                        child: const Text('Delete'),
                      ),
                  ],
                ),
            ],
          );
        },
      );

  Widget _pagination(AnnouncementPage page) {
    final total = (page.count / AnnouncementsRepository.pageSize).ceil();
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE4E7EB))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.outlined(
              tooltip: 'Previous page',
              onPressed: page.hasPrevious
                  ? () => _reload(page: _page - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            const SizedBox(width: 12),
            Flexible(child: Text('Page $_page of $total')),
            const SizedBox(width: 12),
            IconButton.outlined(
              tooltip: 'Next page',
              onPressed: page.hasNext ? () => _reload(page: _page + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInDialog extends StatefulWidget {
  const _SignInDialog({required this.session});

  final AnnouncementSession session;

  @override
  State<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<_SignInDialog> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _working = false;
  String? _error;

  Future<void> _submit() async {
    if (_working || !_form.currentState!.validate()) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await widget.session.signIn(_username.text.trim(), _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = announcementErrorMessage(error);
      });
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_working,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Sign in to Minlife'),
      content: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _username,
                enabled: !_working,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(labelText: 'Username'),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Enter a username.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                enabled: !_working,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Password'),
                validator: (value) =>
                    value!.isEmpty ? 'Enter a password.' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _working ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _working ? null : _submit,
          child: Text(_working ? 'Signing in…' : 'Sign in'),
        ),
      ],
    ),
  );
}

class AnnouncementDetailPage extends StatefulWidget {
  const AnnouncementDetailPage({
    super.key,
    required this.repository,
    required this.id,
  });

  final AnnouncementsRepository repository;
  final String id;

  @override
  State<AnnouncementDetailPage> createState() => _AnnouncementDetailPageState();
}

class _AnnouncementDetailPageState extends State<AnnouncementDetailPage> {
  late Future<Announcement> _detail = widget.repository.detail(widget.id);

  @override
  void didUpdateWidget(covariant AnnouncementDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id) {
      _detail = widget.repository.detail(widget.id);
    }
  }

  @override
  Widget build(BuildContext context) => AnnouncementScaffold(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        const AnnouncementHeading(),
        const SizedBox(height: 20),
        FutureBuilder(
          future: _detail,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return AnnouncementError(
                snapshot.error,
                onRetry: () {
                  final detail = widget.repository.detail(widget.id);
                  setState(() {
                    _detail = detail;
                  });
                },
              );
            }
            final item = snapshot.requireData;
            return AnnouncementCard(
              announcement: item,
              details: SelectableText(item.content),
              onToggle: () => context.goNamed('announcements'),
            );
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => context.goNamed('announcements'),
            child: const Text('All announcements'),
          ),
        ),
      ],
    ),
  );
}
