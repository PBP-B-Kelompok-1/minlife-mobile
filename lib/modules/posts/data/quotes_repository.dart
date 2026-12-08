import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/posts/data/quotes_api_service.dart';
import 'package:minlife_mobile/modules/posts/models/quote.dart';

/// Converts the quotes API response into models.
class QuotesRepository {
  QuotesRepository(this._service, this._apiClient);

  final QuotesApiService _service;
  // ignore: unused_field
  final ApiClient _apiClient;

  Future<Quote> getRandomQuote() async {
    final response = await _service.fetchRandomQuote();
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected "data" to be a list of posts.');
    }

    return Quote.fromJson(data);
  }
}
