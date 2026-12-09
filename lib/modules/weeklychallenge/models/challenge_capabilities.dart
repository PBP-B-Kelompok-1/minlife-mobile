/// Permissions exposed by the challenge capabilities endpoint.
class ChallengeCapabilities {
  /// Creates challenge capabilities.
  const ChallengeCapabilities({
    required this.canCreate,
    required this.canChange,
    required this.canDelete,
  });

  /// Creates capabilities from a contract-shaped JSON object.
  factory ChallengeCapabilities.fromJson(Map<String, dynamic> json) =>
      ChallengeCapabilities(
        canCreate: json['can_create'] as bool,
        canChange: json['can_change'] as bool,
        canDelete: json['can_delete'] as bool,
      );

  final bool canCreate;
  final bool canChange;
  final bool canDelete;
}
