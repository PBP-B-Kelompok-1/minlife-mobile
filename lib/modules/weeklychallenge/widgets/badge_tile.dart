import 'package:flutter/material.dart';

import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_badge.dart';

/// Displays a challenge badge and its award threshold.
class BadgeTile extends StatelessWidget {
  /// Creates a badge tile.
  const BadgeTile({
    required this.apiClient,
    required this.badge,
    required this.threshold,
    super.key,
  });

  final ApiClient apiClient;
  final ChallengeBadge? badge;
  final int? threshold;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final iconUrl = badge?.iconUrl.trim() ?? '';
    final icon = iconUrl.isEmpty
        ? Icon(Icons.workspace_premium, color: colors.primary, size: 40)
        : Image.network(
            apiClient.resolveUrl(iconUrl).toString(),
            width: 48,
            height: 48,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                Icon(Icons.workspace_premium, color: colors.primary, size: 40),
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 48, height: 48, child: Center(child: icon)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ChallengeStrings.badgeTitle,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (badge != null) ...[
                  const SizedBox(height: 4),
                  Text(badge!.name),
                  const SizedBox(height: 4),
                  Text(badge!.description),
                ],
                if (threshold != null) ...[
                  const SizedBox(height: 8),
                  Text(ChallengeStrings.badgeThreshold(threshold!)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
