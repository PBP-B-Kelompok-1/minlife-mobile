import 'package:flutter/material.dart';

import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';

/// Displays an error message and a localized retry action.
class ErrorState extends StatelessWidget {
  /// Creates an error state with [message] and [onRetry].
  const ErrorState({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.error),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: colors.error, size: 36),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text(ChallengeStrings.retry),
          ),
        ],
      ),
    );
  }
}
