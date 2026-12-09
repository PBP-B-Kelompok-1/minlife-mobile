import 'package:flutter/material.dart';

import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_task.dart';

/// Shows all seven challenge days and highlights the current day.
class TaskTimeline extends StatelessWidget {
  /// Creates a timeline from revealed [tasks] and optional [currentDay].
  const TaskTimeline({
    required this.tasks,
    required this.currentDay,
    super.key,
  });

  final List<ChallengeTask> tasks;
  final int? currentDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tasksByDay = {for (final task in tasks) task.dayNumber: task};

    return Column(
      children: List.generate(7, (index) {
        final day = index + 1;
        final task = tasksByDay[day];
        final isCurrentDay = day == currentDay;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isCurrentDay ? colors.primaryContainer : colors.surface,
            border: Border.all(
              color: isCurrentDay ? colors.primary : colors.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: isCurrentDay
                    ? colors.primary
                    : colors.secondaryContainer,
                foregroundColor: isCurrentDay
                    ? colors.onPrimary
                    : colors.onSecondaryContainer,
                child: Text('$day'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task == null
                          ? ChallengeStrings.lockedTask
                          : ChallengeStrings.dayTitle(day, task.title),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (task != null) ...[
                      const SizedBox(height: 4),
                      Text(task.description),
                    ],
                  ],
                ),
              ),
              if (isCurrentDay)
                Icon(Icons.radio_button_checked, color: colors.primary),
            ],
          ),
        );
      }),
    );
  }
}
