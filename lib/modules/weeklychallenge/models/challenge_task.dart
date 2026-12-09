/// One dated task in a weekly challenge.
class ChallengeTask {
  /// Creates a challenge task.
  const ChallengeTask({
    required this.id,
    required this.dayNumber,
    required this.date,
    required this.title,
    required this.description,
  });

  /// Creates a task from a contract-shaped JSON object.
  factory ChallengeTask.fromJson(Map<String, dynamic> json) => ChallengeTask(
    id: json['id'] as int,
    dayNumber: json['day_number'] as int,
    date: DateTime.parse(json['date'] as String),
    title: json['title'] as String,
    description: json['description'] as String,
  );

  final int id;
  final int dayNumber;
  final DateTime date;
  final String title;
  final String description;
}
