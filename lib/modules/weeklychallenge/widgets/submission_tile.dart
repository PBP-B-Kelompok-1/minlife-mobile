import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_submission.dart';

/// Displays a submission summary and links to its post.
class SubmissionTile extends StatelessWidget {
  /// Creates a tile for [submission] and resolves its image with [apiClient].
  const SubmissionTile({
    required this.submission,
    required this.apiClient,
    super.key,
  });

  final ChallengeSubmission submission;
  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final username = submission.user.username;
    final imageUrl = submission.post.imageUrl?.trim() ?? '';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: colors.secondaryContainer,
            foregroundColor: colors.onSecondaryContainer,
            child: username.trim().isEmpty
                ? const Icon(Icons.person_outline)
                : Text(username.trim().substring(0, 1).toUpperCase()),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ChallengeStrings.byUser(username)),
                const SizedBox(height: 4),
                Text(
                  submission.post.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(_formatDate(submission.createdAt)),
                Text(ChallengeStrings.scoreLabel(submission.score)),
                TextButton(
                  onPressed: () => context.pushNamed(
                    'post-detail',
                    pathParameters: {'postId': submission.post.id},
                  ),
                  child: Text(ChallengeStrings.viewPost),
                ),
              ],
            ),
          ),
          if (imageUrl.isNotEmpty) ...[
            const SizedBox(width: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: Image.network(
                apiClient.resolveUrl(imageUrl).toString(),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 56,
                  height: 56,
                  color: colors.surface,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: colors.outline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
