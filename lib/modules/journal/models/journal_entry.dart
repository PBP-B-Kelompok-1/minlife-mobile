class JournalEntry {
  const JournalEntry({
    required this.date,
    required this.snippet,
    required this.visibility,
    required this.updated,
    required this.content,
    required this.exists,
  });

  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    date: json['date'] as String,
    snippet: json['snippet'] as String? ?? '',
    visibility: json['visibility'] as String? ?? 'private',
    updated: json['updated'] as String? ?? '',
    content: json['content'] as String? ?? '',
    exists: json['exists'] as bool? ?? true,
  );

  final String date; // YYYY-MM-DD
  final String snippet;
  final String visibility; // public / private
  final String updated;
  final String content; // HTML
  final bool exists;

  bool get isPublic => visibility == 'public';
}