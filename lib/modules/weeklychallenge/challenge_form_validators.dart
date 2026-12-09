import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';

/// Validates a complete create or PUT challenge form without Flutter widgets.
Map<String, String> validateChallengeForm({
  required String title,
  required String background,
  required String description,
  required String goal,
  required String upvoteThreshold,
  required String weekStart,
  required List<({String dayNumber, String title})> tasks,
}) {
  final errors = <String, String>{};

  void requireValue(String field, String value) {
    if (value.trim().isEmpty) {
      errors[field] = ChallengeStrings.validationRequired;
    }
  }

  requireValue('title', title);
  if (title.trim().runes.length > 150) {
    errors['title'] = ChallengeStrings.validationMaxLength(150);
  }
  requireValue('background', background);
  requireValue('description', description);
  requireValue('goal', goal);
  requireValue('week_start', weekStart);

  if (weekStart.trim().isNotEmpty && !_isDateOnly(weekStart.trim())) {
    errors['week_start'] = ChallengeStrings.validationDate;
  }

  final threshold = int.tryParse(upvoteThreshold.trim());
  if (threshold == null || threshold < 1) {
    errors['upvote_threshold'] = ChallengeStrings.validationThreshold;
  }

  if (tasks.length > 7) {
    errors['tasks'] = ChallengeStrings.validationMaxTasks;
  }
  String? taskError;
  final days = <int>{};
  for (final task in tasks) {
    final day = int.tryParse(task.dayNumber.trim());
    if (day == null || day < 1 || day > 7) {
      taskError ??= ChallengeStrings.validationTaskDay;
    } else if (!days.add(day)) {
      taskError ??= ChallengeStrings.validationDuplicateDay;
    }
    if (task.title.trim().isEmpty) {
      taskError ??= ChallengeStrings.validationRequired;
    } else if (task.title.trim().runes.length > 150) {
      taskError ??= ChallengeStrings.validationMaxLength(150);
    }
  }
  if (taskError != null) errors['tasks'] = taskError;
  return errors;
}

bool _isDateOnly(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return false;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final parsed = DateTime.tryParse(value);
  return year > 0 &&
      parsed != null &&
      parsed.year == year &&
      parsed.month == month &&
      parsed.day == day;
}
