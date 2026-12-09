import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_list_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/challenge_card.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/empty_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/error_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/loading_indicator.dart';

/// Shows searchable and filterable Weekly Challenge results.
class ChallengeListPage extends StatefulWidget {
  /// Creates the challenge-list screen.
  const ChallengeListPage({super.key});

  @override
  State<ChallengeListPage> createState() => _ChallengeListPageState();
}

class _ChallengeListPageState extends State<ChallengeListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<ChallengeListProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChallengeListProvider>();
    final loadingFirstPage =
        provider.status == ChallengeProviderStatus.idle ||
        (provider.status == ChallengeProviderStatus.loading &&
            provider.items.isEmpty);
    final errorWithoutItems =
        provider.status == ChallengeProviderStatus.error &&
        provider.items.isEmpty;
    final empty =
        provider.status == ChallengeProviderStatus.success &&
        provider.items.isEmpty;

    return BasePage(
      floatingActionButton: provider.capabilities?.canCreate == true
          ? FloatingActionButton.extended(
              onPressed: () => unawaited(_openCreate(context, provider)),
              icon: const Icon(Icons.add),
              label: Text(ChallengeStrings.createChallenge),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: provider.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    ChallengeStrings.listTitle,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(ChallengeStrings.listSubtitle),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onChanged: provider.setSearchQuery,
                    decoration: InputDecoration(
                      labelText: ChallengeStrings.searchLabel,
                      hintText: ChallengeStrings.searchHint,
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _filterChips(provider),
                ]),
              ),
            ),
            if (provider.capabilitiesErrorMessage != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ErrorState(
                    message: provider.capabilitiesErrorMessage!,
                    onRetry: provider.refresh,
                  ),
                ),
              ),
            if (loadingFirstPage)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: LoadingIndicator(),
              )
            else if (errorWithoutItems)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ErrorState(
                    message:
                        provider.errorMessage ?? ChallengeStrings.errorGeneric,
                    onRetry: provider.refresh,
                  ),
                ),
              )
            else if (empty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyState(
                    title: ChallengeStrings.emptyList,
                    body: ChallengeStrings.emptyListHint,
                  ),
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final challenge = provider.items[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ChallengeCard(
                        challenge: challenge,
                        onEdit: provider.capabilities?.canChange == true
                            ? () => unawaited(
                                _openEdit(context, provider, challenge.id),
                              )
                            : null,
                        onViewDetails: () => context.pushNamed(
                          'challenge-detail',
                          pathParameters: {'challengeId': '${challenge.id}'},
                        ),
                      ),
                    );
                  }, childCount: provider.items.length),
                ),
              ),
              if (provider.status == ChallengeProviderStatus.error)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ErrorState(
                      message:
                          provider.errorMessage ??
                          ChallengeStrings.errorGeneric,
                      onRetry: provider.refresh,
                    ),
                  ),
                ),
              if (provider.hasMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Center(
                      child: OutlinedButton.icon(
                        onPressed: provider.isLoadingMore
                            ? null
                            : () => unawaited(provider.loadMore()),
                        icon: provider.isLoadingMore
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.expand_more),
                        label: Text(ChallengeStrings.loadMore),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _filterChips(ChallengeListProvider provider) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      _filterChip(
        provider,
        ChallengeListFilter.all,
        ChallengeStrings.statusAll,
      ),
      _filterChip(
        provider,
        ChallengeListFilter.open,
        ChallengeStrings.statusOpen,
      ),
      _filterChip(
        provider,
        ChallengeListFilter.upcoming,
        ChallengeStrings.statusUpcoming,
      ),
      _filterChip(
        provider,
        ChallengeListFilter.past,
        ChallengeStrings.statusPast,
      ),
    ],
  );

  Widget _filterChip(
    ChallengeListProvider provider,
    ChallengeListFilter filter,
    String label,
  ) => ChoiceChip(
    label: Text(label),
    selected: provider.statusFilter == filter,
    onSelected: (_) => unawaited(provider.setStatusFilter(filter)),
  );

  Future<void> _openCreate(
    BuildContext context,
    ChallengeListProvider provider,
  ) async {
    final saved = await context.pushNamed<bool>('challenge-create');
    if (context.mounted && saved == true) await provider.refresh();
  }

  Future<void> _openEdit(
    BuildContext context,
    ChallengeListProvider provider,
    int challengeId,
  ) async {
    final saved = await context.pushNamed<bool>(
      'challenge-edit',
      pathParameters: {'challengeId': '$challengeId'},
    );
    if (context.mounted && saved == true) await provider.refresh();
  }
}
