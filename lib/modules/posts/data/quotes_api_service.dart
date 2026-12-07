import 'package:minlife_mobile/app/api/api_client.dart';

/// HTTP endpoint(s) for the frontpage quote display.
///
/// Keep this class close to the backend contract; model conversion belongs in
/// [QuotesRepository].
class QuotesApiService {
  QuotesApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> fetchRandomQuote() =>
      _apiClient.getJson('/random');
}
