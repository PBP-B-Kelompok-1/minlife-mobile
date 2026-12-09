import 'package:flutter/material.dart';

import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';

/// A centered, localized progress indicator.
class LoadingIndicator extends StatelessWidget {
  /// Creates a loading indicator.
  const LoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 12),
        Text(ChallengeStrings.loading),
      ],
    ),
  );
}
