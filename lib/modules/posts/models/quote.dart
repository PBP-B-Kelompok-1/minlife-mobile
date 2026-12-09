/// Quote model. From the custom minnimalist-quotes api
class Quote {
  const Quote({
    required this.quote,
    required this.author,
    required this.year,
  });

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
    quote: json['quote'] as String,
    author: json['author'] as String,
    year: json['year'] as String,
  );

  final String quote;
  final String author;
  final String year;
}
