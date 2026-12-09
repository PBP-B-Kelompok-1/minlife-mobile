class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.displayDate,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) => Announcement(
    id: json['id'] as String,
    title: json['title'] as String,
    content: json['content'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    displayDate: json['created_at_display'] as String,
  );

  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final String displayDate;
}

enum AnnouncementSort { newest, oldest }

class AnnouncementPage {
  const AnnouncementPage({
    required this.results,
    required this.count,
    required this.hasNext,
    required this.hasPrevious,
  });

  factory AnnouncementPage.fromJson(Map<String, dynamic> json) =>
      AnnouncementPage(
        results: List.unmodifiable(
          (json['results'] as List).map(
            (item) => Announcement.fromJson(item as Map<String, dynamic>),
          ),
        ),
        count: json['count'] as int,
        hasNext: json['next'] != null,
        hasPrevious: json['previous'] != null,
      );

  final List<Announcement> results;
  final int count;
  final bool hasNext;
  final bool hasPrevious;
}

class AnnouncementCapabilities {
  const AnnouncementCapabilities({
    this.canCreate = false,
    this.canChange = false,
    this.canDelete = false,
  });

  factory AnnouncementCapabilities.fromJson(Map<String, dynamic> json) =>
      AnnouncementCapabilities(
        canCreate: json['can_create'] == true,
        canChange: json['can_change'] == true,
        canDelete: json['can_delete'] == true,
      );

  final bool canCreate;
  final bool canChange;
  final bool canDelete;
}
