import 'package:flutter/material.dart';

import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';

/// Displays a localized challenge status.
class ChallengeStatusChip extends StatelessWidget {
  /// Creates a status chip for the API [status].
  const ChallengeStatusChip({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, background, foreground) = switch (status) {
      'open' => (
        ChallengeStrings.statusOpen,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      'upcoming' => (
        ChallengeStrings.statusUpcoming,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      'past' => (ChallengeStrings.statusPast, colors.surface, colors.onSurface),
      _ => (ChallengeStrings.errorGeneric, colors.surface, colors.onSurface),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}
