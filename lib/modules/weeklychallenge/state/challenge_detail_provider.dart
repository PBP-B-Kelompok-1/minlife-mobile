import 'package:flutter/foundation.dart';

import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_capabilities.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_submission.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';

/// The supported orderings for challenge submissions.
enum ChallengeSubmissionSort { score, newest }

/// Loads challenge detail, its submissions, and permission capabilities.
class ChallengeDetailProvider extends ChangeNotifier {
  /// Creates a detail provider for [challengeId] backed by [service].
  ChallengeDetailProvider({required this.service, required this.challengeId});

  final ChallengeApiService service;
  final int challengeId;
  final List<ChallengeSubmission> _submissions = [];
  int _challengeGeneration = 0;
  int _submissionsGeneration = 0;
  int _capabilitiesGeneration = 0;
  int _deleteGeneration = 0;
  int _nextSubmissionPage = 1;
  bool _disposed = false;

  ChallengeProviderStatus status = ChallengeProviderStatus.idle;
  ChallengeProviderStatus submissionsStatus = ChallengeProviderStatus.idle;
  ChallengeProviderStatus capabilitiesStatus = ChallengeProviderStatus.idle;
  ChallengeProviderStatus deleteStatus = ChallengeProviderStatus.idle;
  ChallengeSubmissionSort sort = ChallengeSubmissionSort.score;
  Challenge? challenge;
  ChallengeCapabilities? capabilities;
  String? errorMessage;
  String? submissionsErrorMessage;
  String? capabilitiesErrorMessage;
  String? deleteErrorMessage;
  bool hasMoreSubmissions = false;
  bool isLoadingMoreSubmissions = false;

  /// Returns an unmodifiable snapshot of the submissions.
  List<ChallengeSubmission> get submissions => List.unmodifiable(_submissions);

  /// Loads the challenge, submissions, and capabilities.
  Future<void> load() async {
    if (_disposed) return;

    final challengeGeneration = ++_challengeGeneration;
    final submissionsGeneration = ++_submissionsGeneration;
    final capabilitiesGeneration = ++_capabilitiesGeneration;
    status = ChallengeProviderStatus.loading;
    submissionsStatus = ChallengeProviderStatus.loading;
    capabilitiesStatus = ChallengeProviderStatus.loading;
    _nextSubmissionPage = 1;
    hasMoreSubmissions = false;
    isLoadingMoreSubmissions = false;
    errorMessage = null;
    submissionsErrorMessage = null;
    capabilitiesErrorMessage = null;
    _notifyListeners();

    await Future.wait([
      _loadChallenge(challengeGeneration),
      _loadSubmissions(submissionsGeneration),
      _loadCapabilities(capabilitiesGeneration),
    ]);
  }

  /// Reloads the challenge, submissions, and capabilities.
  Future<void> refresh() => load();

  /// Toggles between score and newest submission ordering.
  Future<void> toggleSort() => setSort(
    sort == ChallengeSubmissionSort.score
        ? ChallengeSubmissionSort.newest
        : ChallengeSubmissionSort.score,
  );

  /// Sets the submission ordering and reloads the submissions.
  Future<void> setSort(ChallengeSubmissionSort value) async {
    if (value == sort || _disposed) return;
    sort = value;
    _notifyListeners();
    await _reloadSubmissions();
  }

  /// Reloads only the first page of submissions.
  Future<void> refreshSubmissions() => _reloadSubmissions();

  /// Appends the next submissions page when one is available.
  Future<void> loadMoreSubmissions() async {
    if (_disposed || !hasMoreSubmissions || isLoadingMoreSubmissions) return;

    final generation = _submissionsGeneration;
    final page = _nextSubmissionPage;
    isLoadingMoreSubmissions = true;
    _notifyListeners();
    await _loadSubmissions(generation, page: page, append: true);
    if (_disposed || generation != _submissionsGeneration) return;
    isLoadingMoreSubmissions = false;
    _notifyListeners();
  }

  /// Deletes this challenge and exposes its result independently of loading.
  Future<void> deleteChallenge() async {
    if (_disposed || deleteStatus == ChallengeProviderStatus.loading) return;

    final generation = ++_deleteGeneration;
    deleteStatus = ChallengeProviderStatus.loading;
    deleteErrorMessage = null;
    _notifyListeners();

    try {
      await service.deleteChallenge(challengeId);
      if (_disposed || generation != _deleteGeneration) return;
      deleteStatus = ChallengeProviderStatus.success;
    } catch (error) {
      if (_disposed || generation != _deleteGeneration) return;
      deleteStatus = ChallengeProviderStatus.error;
      deleteErrorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  Future<void> _reloadSubmissions() async {
    if (_disposed) return;
    final generation = ++_submissionsGeneration;
    _nextSubmissionPage = 1;
    hasMoreSubmissions = false;
    isLoadingMoreSubmissions = false;
    submissionsStatus = ChallengeProviderStatus.loading;
    submissionsErrorMessage = null;
    _notifyListeners();
    await _loadSubmissions(generation);
  }

  Future<void> _loadChallenge(int generation) async {
    try {
      final response = await service.fetchChallenge(challengeId);
      final result = Challenge.fromJson(response);
      if (_disposed || generation != _challengeGeneration) return;
      challenge = result;
      status = ChallengeProviderStatus.success;
      errorMessage = null;
    } catch (error) {
      if (_disposed || generation != _challengeGeneration) return;
      status = ChallengeProviderStatus.error;
      errorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  Future<void> _loadSubmissions(
    int generation, {
    int page = 1,
    bool append = false,
  }) async {
    try {
      final response = await service.fetchSubmissions(
        challengeId,
        sort: sort.name,
        page: page,
      );
      final results = response['results'] as List<dynamic>;
      final parsed = results
          .map(
            (item) =>
                ChallengeSubmission.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false);
      if (_disposed || generation != _submissionsGeneration) return;
      if (append) {
        _submissions.addAll(parsed);
      } else {
        _submissions
          ..clear()
          ..addAll(parsed);
      }
      _nextSubmissionPage = page + 1;
      hasMoreSubmissions = response['next'] != null;
      submissionsStatus = ChallengeProviderStatus.success;
      submissionsErrorMessage = null;
    } catch (error) {
      if (_disposed || generation != _submissionsGeneration) return;
      submissionsStatus = ChallengeProviderStatus.error;
      submissionsErrorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  Future<void> _loadCapabilities(int generation) async {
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
    _challengeGeneration++;
    _submissionsGeneration++;
    _capabilitiesGeneration++;
    _deleteGeneration++;
    super.dispose();
  }
}
