/// Badge metadata returned with a challenge.
class ChallengeBadge {
  /// Creates badge metadata.
  const ChallengeBadge({
    required this.id,
    required this.name,
    required this.description,
    required this.iconUrl,
  });

  /// Creates a badge from a contract-shaped JSON object.
  factory ChallengeBadge.fromJson(Map<String, dynamic> json) => ChallengeBadge(
    id: json['id'] as int,
    name: json['name'] as String,
    description: json['description'] as String,
    iconUrl: json['icon_url'] as String,
  );

  final int id;
  final String name;
  final String description;
  final String iconUrl;
}
