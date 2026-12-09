import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_task.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/current_challenge_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/badge_tile.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/challenge_status_chip.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/empty_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/error_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/loading_indicator.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/submission_tile.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/task_timeline.dart';

/// Shows the current challenge and a preview of its submissions.
class CurrentChallengePage extends StatelessWidget {
  /// Creates the current challenge screen.
  const CurrentChallengePage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CurrentChallengeProvider>();
    final isLoggedIn = context.watch<SessionUser>().isLoggedIn;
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
        content = challenge == null
            ? EmptyState(
                title: ChallengeStrings.noActiveChallenge,
                body: ChallengeStrings.noActiveChallengeBody,
                actionLabel: ChallengeStrings.exploreAllChallenges,
                onAction: () => context.pushNamed('challenge-list'),
              )
            : _CurrentChallengeContent(
                challenge: challenge,
                provider: provider,
                isLoggedIn: isLoggedIn,
                apiClient: apiClient,
              );
    }

    final contentWithCapabilityError = provider.capabilitiesErrorMessage == null
        ? content
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErrorState(
                message: provider.capabilitiesErrorMessage!,
                onRetry: provider.refresh,
              ),
              const SizedBox(height: 12),
              content,
            ],
          );

    return BasePage(
      body: RefreshIndicator(
        onRefresh: provider.refresh,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: contentWithCapabilityError,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrentChallengeContent extends StatelessWidget {
  const _CurrentChallengeContent({
    required this.challenge,
    required this.provider,
    required this.isLoggedIn,
    required this.apiClient,
  });

  final Challenge challenge;
  final CurrentChallengeProvider provider;
  final bool isLoggedIn;
  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    final todayTask = _taskForDay(challenge.tasks, challenge.currentDay);
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                challenge.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
              const SizedBox(height: 12),
              Text(
                '${ChallengeStrings.period} '
                '${_formatDate(challenge.weekStart)}'
                '${challenge.weekEnd == null ? '' : ' - ${_formatDate(challenge.weekEnd!)}'}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _Section(
          title: ChallengeStrings.timelineLabel,
          child: TaskTimeline(
            tasks: challenge.tasks ?? const [],
            currentDay: challenge.currentDay,
          ),
        ),
        const SizedBox(height: 16),
        _Section(
          title: ChallengeStrings.progressTitle,
          child: _todayTask(context, todayTask, challenge.currentDay),
        ),
        if (challenge.goal != null) ...[
          const SizedBox(height: 16),
          _Section(
            title: ChallengeStrings.goalTitle,
            child: Text(challenge.goal!),
          ),
        ],
        const SizedBox(height: 16),
        BadgeTile(
          apiClient: apiClient,
          badge: challenge.badge,
          threshold: challenge.upvoteThreshold,
        ),
        const SizedBox(height: 16),
        Text(
          ChallengeStrings.submissionsShared(
            challenge.submissionCount ?? provider.submissions.length,
          ),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                ChallengeStrings.progressSubtitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: () => context.pushNamed(
                'challenge-detail',
                pathParameters: {'challengeId': '${challenge.id}'},
              ),
              child: Text(ChallengeStrings.seeAll),
            ),
          ],
        ),
        if (provider.submissions.isEmpty) ...[
          Text(ChallengeStrings.noSubmissionsThisWeek),
          const SizedBox(height: 4),
          Text(ChallengeStrings.beFirstToShare),
        ] else
          for (final submission in provider.submissions)
            SubmissionTile(submission: submission, apiClient: apiClient),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (challenge.hasSubmitted == true)
              FilledButton(
                onPressed: null,
                child: Text(ChallengeStrings.alreadySubmitted),
              )
            else if (!isLoggedIn)
              OutlinedButton(
                onPressed: () => context.pushNamed('login'),
                child: Text(ChallengeStrings.loginToJoin),
              )
            else if (challenge.status == 'open' &&
                challenge.hasSubmitted == false)
              FilledButton(
                onPressed: () => context.pushNamed('post-create'),
                child: Text(ChallengeStrings.shareProgress),
              ),
            OutlinedButton(
              onPressed: () => context.pushNamed('challenge-list'),
              child: Text(ChallengeStrings.exploreAllChallenges),
            ),
          ],
        ),
      ],
    );
  }

  Widget _todayTask(
    BuildContext context,
    ChallengeTask? task,
    int? currentDay,
  ) {
    final colors = Theme.of(context).colorScheme;
    final title = task == null
        ? currentDay == null
              ? ChallengeStrings.noTasks
              : ChallengeStrings.lockedTask
        : ChallengeStrings.dayTitle(task.dayNumber, task.title);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (task != null) ...[
            const SizedBox(height: 6),
            Text(task.description),
          ],
        ],
      ),
    );
  }

  ChallengeTask? _taskForDay(List<ChallengeTask>? tasks, int? day) {
    if (day == null) return null;
    for (final task in tasks ?? const <ChallengeTask>[]) {
      if (task.dayNumber == day) return task;
    }
    return null;
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      child,
    ],
  );
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
