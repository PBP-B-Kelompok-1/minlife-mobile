class Tag {
  const Tag({required this.id, required this.title});

  factory Tag.fromJson(Map<String, dynamic> json) =>
      Tag(id: json['id'] as String, title: json['title'] as String);

  final String id;
  final String title;
}
