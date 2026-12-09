import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_task.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_detail_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/badge_tile.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/challenge_status_chip.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/empty_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/error_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/loading_indicator.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/submission_tile.dart';

/// Shows challenge details, revealed tasks, and the submission leaderboard.
class ChallengeDetailPage extends StatelessWidget {
  /// Creates a challenge detail screen.
  const ChallengeDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChallengeDetailProvider>();
    final apiClient = context.read<ApiClient>();
    final Widget content;
    switch (provider.status) {
      case ChallengeProviderStatus.idle:
      case ChallengeProviderStatus.loading:
        content = const LoadingIndicator();
      case ChallengeProviderStatus.error:
        content = ErrorState(
          message: provider.errorMessage ?? ChallengeStrings.errorGeneric,
          onRetry: provider.refresh,
        );
      case ChallengeProviderStatus.success:
        final challenge = provider.challenge;
        content = challenge == null || challenge.isTeaser == true
            ? ErrorState(
                message: ChallengeStrings.errorNotFound,
                onRetry: provider.refresh,
              )
            : _DetailContent(
                challenge: challenge,
                provider: provider,
                apiClient: apiClient,
              );
    }

    return BasePage(
      appBar: AppBar(
        title: Text(ChallengeStrings.challengeDetail),
        actions: [
          if (provider.challenge != null &&
              provider.capabilities?.canChange == true)
            IconButton(
              tooltip: ChallengeStrings.edit,
              onPressed: provider.challenge == null
                  ? null
                  : () => unawaited(_openEdit(context, provider.challenge!.id)),
              icon: const Icon(Icons.edit_outlined),
            ),
          if (provider.challenge != null &&
              provider.capabilities?.canDelete == true)
            IconButton(
              tooltip: ChallengeStrings.delete,
              onPressed:
                  provider.deleteStatus == ChallengeProviderStatus.loading
                  ? null
                  : () => unawaited(_confirmDelete(context, provider)),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: provider.refresh,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(padding: const EdgeInsets.all(16), child: content),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEdit(BuildContext context, int challengeId) async {
    final changed = await context.pushNamed<bool>(
      'challenge-edit',
      pathParameters: {'challengeId': '$challengeId'},
    );
    if (context.mounted && changed == true) {
      await context.read<ChallengeDetailProvider>().refresh();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ChallengeDetailProvider provider,
  ) async {
    final challenge = provider.challenge;
    if (challenge == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ChallengeStrings.deleteQuestion),
        content: Text(ChallengeStrings.deleteBody(challenge.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(ChallengeStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(ChallengeStrings.deleteConfirm),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    await _delete(context, provider);
  }

  Future<void> _delete(
    BuildContext context,
    ChallengeDetailProvider provider,
  ) async {
    await provider.deleteChallenge();
    if (!context.mounted) return;
    if (provider.deleteStatus == ChallengeProviderStatus.success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ChallengeStrings.deletedSuccess)));
      context.pop(true);
    }
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    required this.challenge,
    required this.provider,
    required this.apiClient,
  });

  final Challenge challenge;
  final ChallengeDetailProvider provider;
  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    final tasks = challenge.tasks ?? const <ChallengeTask>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (provider.capabilitiesErrorMessage != null) ...[
          ErrorState(
            message: provider.capabilitiesErrorMessage!,
            onRetry: provider.refresh,
          ),
          const SizedBox(height: 12),
        ],
        _header(context),
        const SizedBox(height: 16),
        _section(
          context,
          ChallengeStrings.aboutChallenge,
          Text(
            '${challenge.background ?? ''}\n\n${challenge.description ?? ''}',
          ),
        ),
        const SizedBox(height: 16),
        _section(context, ChallengeStrings.goal, Text(challenge.goal ?? '')),
        const SizedBox(height: 16),
        BadgeTile(
          apiClient: apiClient,
          badge: challenge.badge,
          threshold: challenge.upvoteThreshold,
        ),
        const SizedBox(height: 16),
        _section(
          context,
          ChallengeStrings.dailyTasks,
          _taskList(context, tasks),
        ),
        if (challenge.status == 'open' && (challenge.currentDay ?? 1) < 7) ...[
          const SizedBox(height: 8),
          Text(ChallengeStrings.nextTasksOpenDaily),
        ],
        const SizedBox(height: 20),
        _leaderboard(context),
        if (provider.deleteErrorMessage != null) ...[
          const SizedBox(height: 12),
          ErrorState(
            message: provider.deleteErrorMessage!,
            onRetry: () => unawaited(_retryDelete(context)),
          ),
        ],
      ],
    );
  }

  Widget _header(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(AppTheme.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(challenge.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(ChallengeStrings.challengeNumber(challenge.id)),
            ChallengeStatusChip(status: challenge.status),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${ChallengeStrings.period} ${_formatDate(challenge.weekStart)}'
          '${challenge.weekEnd == null ? '' : ' - ${_formatDate(challenge.weekEnd!)}'}',
        ),
      ],
    ),
  );

  Widget _taskList(BuildContext context, List<ChallengeTask> tasks) {
    if (tasks.isEmpty) return const Text(ChallengeStrings.noTasks);
    return Column(
      children: [
        for (final task in tasks)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ChallengeStrings.dayTitle(task.dayNumber, task.title)),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(task.description),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _leaderboard(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        ChallengeStrings.leaderboardTitle,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 4),
      Text(ChallengeStrings.submissionsCount(challenge.submissionCount ?? 0)),
      const SizedBox(height: 4),
      Text(ChallengeStrings.scoreExplanation),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(ChallengeStrings.sortLabel),
          ChoiceChip(
            label: Text(ChallengeStrings.sortTopScore),
            selected: provider.sort == ChallengeSubmissionSort.score,
            onSelected: (_) =>
                unawaited(provider.setSort(ChallengeSubmissionSort.score)),
          ),
          ChoiceChip(
            label: Text(ChallengeStrings.sortNewest),
            selected: provider.sort == ChallengeSubmissionSort.newest,
            onSelected: (_) =>
                unawaited(provider.setSort(ChallengeSubmissionSort.newest)),
          ),
        ],
      ),
      if (provider.submissionsStatus == ChallengeProviderStatus.loading &&
          provider.submissions.isEmpty)
        const LoadingIndicator()
      else if (provider.submissionsStatus == ChallengeProviderStatus.error)
        ErrorState(
          message:
              provider.submissionsErrorMessage ?? ChallengeStrings.errorGeneric,
          onRetry: provider.refreshSubmissions,
        )
      else if (provider.submissions.isEmpty)
        const EmptyState(title: ChallengeStrings.noSubmissions)
      else ...[
        for (final submission in provider.submissions)
          SubmissionTile(submission: submission, apiClient: apiClient),
        if (provider.hasMoreSubmissions)
          Align(
            alignment: AlignmentDirectional.center,
            child: OutlinedButton(
              onPressed: provider.isLoadingMoreSubmissions
                  ? null
                  : () => unawaited(provider.loadMoreSubmissions()),
              child: provider.isLoadingMoreSubmissions
                  ? const CircularProgressIndicator()
                  : const Text(ChallengeStrings.loadMore),
            ),
          ),
      ],
    ],
  );

  Future<void> _retryDelete(BuildContext context) async {
    await provider.deleteChallenge();
    if (!context.mounted ||
        provider.deleteStatus != ChallengeProviderStatus.success) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(ChallengeStrings.deletedSuccess)));
    context.pop(true);
  }

  Widget _section(BuildContext context, String title, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      child,
    ],
  );
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
