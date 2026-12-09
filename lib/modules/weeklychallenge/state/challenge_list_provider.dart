import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_capabilities.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_page.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';

const _searchDebounce = Duration(milliseconds: 400);

/// The supported challenge-list filters.
enum ChallengeListFilter { all, open, upcoming, past }

/// Loads and manages the filterable, paginated challenge list.
class ChallengeListProvider extends ChangeNotifier {
  /// Creates a list provider backed by [service].
  ChallengeListProvider(this.service);

  final ChallengeApiService service;
  final List<Challenge> _items = [];
  Timer? _searchTimer;
  int _requestGeneration = 0;
  int _capabilitiesGeneration = 0;
  int _nextPage = 1;
  bool _disposed = false;

  ChallengeProviderStatus status = ChallengeProviderStatus.idle;
  ChallengeProviderStatus capabilitiesStatus = ChallengeProviderStatus.idle;
  ChallengeListFilter statusFilter = ChallengeListFilter.all;
  String searchQuery = '';
  String? errorMessage;
  String? capabilitiesErrorMessage;
  ChallengeCapabilities? capabilities;
  bool hasMore = false;
  bool isLoadingMore = false;

  /// Returns an unmodifiable snapshot of the current list.
  List<Challenge> get items => List.unmodifiable(_items);

  /// Loads the first page and the current user's capabilities.
  Future<void> load() => _loadFirstPage(loadCapabilities: true);

  /// Refreshes the list and capabilities while retaining visible items.
  Future<void> refresh() =>
      _loadFirstPage(preserveItems: true, loadCapabilities: true);

  /// Changes the status filter and immediately loads its first page.
  Future<void> setStatusFilter(ChallengeListFilter filter) {
    if (filter == statusFilter) return Future<void>.value();
    statusFilter = filter;
    return _loadFirstPage();
  }

  /// Updates the search text and loads results after the 400 ms debounce.
  void setSearchQuery(String query) {
    if (query == searchQuery || _disposed) return;

    searchQuery = query;
    _searchTimer?.cancel();
    final generation = ++_requestGeneration;
    _nextPage = 1;
    hasMore = false;
    isLoadingMore = false;
    _items.clear();
    status = ChallengeProviderStatus.loading;
    errorMessage = null;
    _notifyListeners();

    _searchTimer = Timer(_searchDebounce, () {
      unawaited(_fetchPage(generation, page: 1));
    });
  }

  /// Appends the next result page when one is available.
  Future<void> loadMore() async {
    if (_disposed || !hasMore || isLoadingMore) return;

    final generation = _requestGeneration;
    final page = _nextPage;
    isLoadingMore = true;
    status = ChallengeProviderStatus.loading;
    errorMessage = null;
    _notifyListeners();

    await _fetchPage(generation, page: page, append: true);
    if (!_disposed && generation == _requestGeneration) {
      isLoadingMore = false;
      _notifyListeners();
    }
  }

  Future<void> _loadFirstPage({
    bool preserveItems = false,
    bool loadCapabilities = false,
  }) async {
    if (_disposed) return;

    _searchTimer?.cancel();
    _searchTimer = null;
    final generation = ++_requestGeneration;
    _nextPage = 1;
    hasMore = false;
    isLoadingMore = false;
    if (!preserveItems) _items.clear();
    status = ChallengeProviderStatus.loading;
    errorMessage = null;
    _notifyListeners();

    final requests = <Future<void>>[_fetchPage(generation, page: 1)];
    if (loadCapabilities) requests.add(_loadCapabilities());
    await Future.wait(requests);
  }

  Future<void> _fetchPage(
    int generation, {
    required int page,
    bool append = false,
  }) async {
    try {
      final response = await service.fetchChallenges(
        status: statusFilter.name,
        query: searchQuery,
        page: page,
      );
      final result = ChallengePage.fromJson(response);
      if (_disposed || generation != _requestGeneration) return;

      if (append) {
        _items.addAll(result.results);
      } else {
        _items
          ..clear()
          ..addAll(result.results);
      }
      _nextPage = page + 1;
      hasMore = result.next != null;
      status = ChallengeProviderStatus.success;
      errorMessage = null;
    } catch (error) {
      if (_disposed || generation != _requestGeneration) return;
      status = ChallengeProviderStatus.error;
      errorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  Future<void> _loadCapabilities() async {
    final generation = ++_capabilitiesGeneration;
    capabilitiesStatus = ChallengeProviderStatus.loading;
    capabilitiesErrorMessage = null;
    _notifyListeners();

    try {
      final response = await service.fetchCapabilities();
      final result = ChallengeCapabilities.fromJson(response);
      if (_disposed || generation != _capabilitiesGeneration) return;
      capabilities = result;
      capabilitiesStatus = ChallengeProviderStatus.success;
      capabilitiesErrorMessage = null;
    } catch (error) {
      if (_disposed || generation != _capabilitiesGeneration) return;
      capabilitiesStatus = ChallengeProviderStatus.error;
      capabilitiesErrorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  String _messageFor(Object error) => error is ChallengeApiException
      ? error.message
      : ChallengeStrings.errorGeneric;

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchTimer?.cancel();
    _requestGeneration++;
    _capabilitiesGeneration++;
    super.dispose();
  }
}
