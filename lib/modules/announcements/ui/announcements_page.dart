import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcement_widgets.dart';

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key, required this.repository});

  final AnnouncementsRepository repository;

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

  @override
  void initState() {
    super.initState();
    _list = _load();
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
  Widget build(BuildContext context) => AnnouncementScaffold(
    child: RefreshIndicator(
      onRefresh: _reload,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            sliver: SliverList.list(
              children: [
                const AnnouncementHeading(),
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search announcements',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _search.clear();
                        _reload(page: 1);
                      },
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                  onSubmitted: (_) => _reload(page: 1),
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 300),
                      () => _reload(page: 1),
                    );
                  },
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: DropdownButton<AnnouncementSort>(
                    value: _sort,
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
              ],
            ),
          ),
          FutureBuilder(
            future: _list,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                final pageMissing =
                    _page > 1 &&
                    snapshot.error is ApiException &&
                    (snapshot.error as ApiException).statusCode == 404;
                return SliverToBoxAdapter(
                  child: AnnouncementError(
                    snapshot.error,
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
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: page.results.length + 1,
                  itemBuilder: (context, index) {
                    if (index == page.results.length) return _pagination(page);
                    final item = page.results[index];
                    return Padding(
                      key: ValueKey(item.id),
                      padding: const EdgeInsets.only(bottom: 14),
                      child: AnnouncementCard(
                        announcement: item,
                        onToggle: () => _toggle(item.id),
                        details: _expandedId == item.id
                            ? FutureBuilder(
                                future: _details,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState !=
                                      ConnectionState.done) {
                                    return const LinearProgressIndicator();
                                  }
                                  if (snapshot.hasError) {
                                    return AnnouncementError(
                                      snapshot.error,
                                      onRetry: () => setState(() {
                                        _details = widget.repository.detail(
                                          item.id,
                                        );
                                      }),
                                    );
                                  }
                                  return SelectableText(
                                    snapshot.requireData.content,
                                  );
                                },
                              )
                            : null,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    ),
  );

  Widget _pagination(AnnouncementPage page) {
    if (!page.hasPrevious && !page.hasNext) return const SizedBox.shrink();
    final total = (page.count / AnnouncementsRepository.pageSize).ceil();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous page',
          onPressed: page.hasPrevious ? () => _reload(page: _page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text('Page $_page of $total'),
        IconButton(
          tooltip: 'Next page',
          onPressed: page.hasNext ? () => _reload(page: _page + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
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
    if (widget.id != oldWidget.id)
      _detail = widget.repository.detail(widget.id);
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
            if (snapshot.hasError)
              return AnnouncementError(
                snapshot.error,
                onRetry: () => setState(
                  () => _detail = widget.repository.detail(widget.id),
                ),
              );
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
