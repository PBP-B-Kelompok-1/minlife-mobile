import 'challenge.dart';

/// A page of challenges returned by Django REST Framework pagination.
class ChallengePage {
  /// Creates a page of challenges.
  const ChallengePage({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  /// Creates a challenge page from a contract-shaped JSON object.
  factory ChallengePage.fromJson(Map<String, dynamic> json) => ChallengePage(
    count: json['count'] as int,
    next: json['next'] as String?,
    previous: json['previous'] as String?,
    results: (json['results'] as List<dynamic>)
        .map((item) => Challenge.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  final int count;
  final String? next;
  final String? previous;
  final List<Challenge> results;
}
