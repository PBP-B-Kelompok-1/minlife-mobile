import 'package:flutter/foundation.dart';

import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_capabilities.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge_submission.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';

/// Loads the active challenge, its top submissions, and user capabilities.
class CurrentChallengeProvider extends ChangeNotifier {
  /// Creates the provider with the challenge API [service].
  CurrentChallengeProvider(this.service);

  final ChallengeApiService service;
  int _generation = 0;
  bool _disposed = false;
  List<ChallengeSubmission> _submissions = const [];

  ChallengeProviderStatus status = ChallengeProviderStatus.idle;
  String? errorMessage;
  String? capabilitiesErrorMessage;
  Challenge? challenge;
  ChallengeCapabilities? capabilities;

  /// Returns an unmodifiable snapshot of the top submissions.
  List<ChallengeSubmission> get submissions => List.unmodifiable(_submissions);

  /// Fetches the current challenge, preview submissions, and capabilities.
  Future<void> load() async {
    if (_disposed) return;

    final generation = ++_generation;
    status = ChallengeProviderStatus.loading;
    errorMessage = null;
    capabilitiesErrorMessage = null;
    _notifyListeners();

    try {
      final challengeResponse = await service.fetchCurrentChallenge();
      final loadedChallenge = challengeResponse == null
          ? null
          : Challenge.fromJson(challengeResponse);
      final capabilitiesFuture = _fetchCapabilities();

      if (loadedChallenge == null) {
        if (_disposed || generation != _generation) return;
        challenge = null;
        capabilities = null;
        _submissions = const [];
        status = ChallengeProviderStatus.success;
        errorMessage = null;
        _notifyListeners();

        final capabilityResult = await capabilitiesFuture;
        if (_disposed || generation != _generation) return;
        capabilities = capabilityResult.value;
        capabilitiesErrorMessage = capabilityResult.error;
        _notifyListeners();
        return;
      }

      final submissionResponse = await service.fetchSubmissions(
        loadedChallenge.id,
        sort: 'score',
        page: 1,
        pageSize: 3,
      );
      final loadedSubmissions = (submissionResponse['results'] as List<dynamic>)
          .map(
            (item) =>
                ChallengeSubmission.fromJson(item as Map<String, dynamic>),
          )
          .take(3)
          .toList(growable: false);
      final capabilityResult = await capabilitiesFuture;

      if (_disposed || generation != _generation) return;
      challenge = loadedChallenge;
      capabilities = capabilityResult.value;
      capabilitiesErrorMessage = capabilityResult.error;
      _submissions = loadedSubmissions;
      status = ChallengeProviderStatus.success;
      errorMessage = null;
    } catch (error) {
      if (_disposed || generation != _generation) return;
      status = ChallengeProviderStatus.error;
      errorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  Future<({ChallengeCapabilities? value, String? error})>
  _fetchCapabilities() async {
    try {
      return (
        value: ChallengeCapabilities.fromJson(
          await service.fetchCapabilities(),
        ),
        error: null,
      );
    } catch (error) {
      return (value: null, error: _messageFor(error));
    }
  }

  String _messageFor(Object error) => error is ChallengeApiException
      ? error.message
      : ChallengeStrings.errorGeneric;

  /// Reloads the current challenge and its related preview data.
  Future<void> refresh() => load();

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
