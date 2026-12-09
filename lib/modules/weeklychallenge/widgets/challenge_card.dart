import 'package:flutter/material.dart';

import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/challenge_status_chip.dart';

/// Displays a challenge list result, keeping teasers locked.
class ChallengeCard extends StatelessWidget {
  /// Creates a card for [challenge].
  const ChallengeCard({
    required this.challenge,
    required this.onViewDetails,
    this.onEdit,
    super.key,
  });

  final Challenge challenge;
  final VoidCallback onViewDetails;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isTeaser = challenge.isTeaser == true;

    return Card(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    challenge.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (isTeaser) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.lock_outline, color: colors.outline),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChallengeStatusChip(status: challenge.status),
                Text(
                  ChallengeStrings.startsOn(_formatDate(challenge.weekStart)),
                ),
              ],
            ),
            if (!isTeaser && challenge.submissionCount != null) ...[
              const SizedBox(height: 8),
              Text(
                ChallengeStrings.submissionsCount(challenge.submissionCount!),
              ),
            ],
            if (!isTeaser && challenge.badge != null) ...[
              const SizedBox(height: 4),
              Text(challenge.badge!.name),
            ],
            if (!isTeaser) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  if (onEdit != null)
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(ChallengeStrings.edit),
                    ),
                  TextButton(
                    onPressed: onViewDetails,
                    child: Text(ChallengeStrings.viewDetail),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
