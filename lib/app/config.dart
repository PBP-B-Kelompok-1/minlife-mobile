/// Address of the Django backend (no trailing slash).
///
/// Use localhost:8000 for Chrome / desktop with Django running locally, or
/// 10.0.2.2:8000 for an Android emulator with Django running on the host.
const String kBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://clement-kevin-minlifecommunity.pws.cs.ui.ac.id',
  );

const String quotesApiUrl = String.fromEnvironment(
    'API_QUOTES_URL',
    defaultValue: 'https://jovan-finesta-minimalist-quotes-api.pws.cs.ui.ac.id/',
  );

