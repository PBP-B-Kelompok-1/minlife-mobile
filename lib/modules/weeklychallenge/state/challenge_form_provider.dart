import 'package:flutter/foundation.dart';

import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_form_validators.dart';
import 'package:minlife_mobile/modules/weeklychallenge/data/challenge_api_service.dart';
import 'package:minlife_mobile/modules/weeklychallenge/models/challenge.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';

/// One editable task row in a challenge form.
@immutable
class ChallengeFormTask {
  const ChallengeFormTask({
    required this.dayNumber,
    required this.title,
    required this.description,
    this.isRemoved = false,
  });

  final String dayNumber;
  final String title;
  final String description;
  final bool isRemoved;

  ChallengeFormTask copyWith({
    String? dayNumber,
    String? title,
    String? description,
    bool? isRemoved,
  }) => ChallengeFormTask(
    dayNumber: dayNumber ?? this.dayNumber,
    title: title ?? this.title,
    description: description ?? this.description,
    isRemoved: isRemoved ?? this.isRemoved,
  );
}

/// Loads and saves the complete writable challenge form.
class ChallengeFormProvider extends ChangeNotifier {
  /// Creates a create form, or an edit form when [challengeId] is supplied.
  ChallengeFormProvider({required this.service, this.challengeId})
    : status = challengeId == null
          ? ChallengeProviderStatus.success
          : ChallengeProviderStatus.idle;

  final ChallengeApiService service;
  final int? challengeId;
  final List<ChallengeFormTask> _tasks = [];
  bool _disposed = false;
  int _loadGeneration = 0;
  int _saveGeneration = 0;

  ChallengeProviderStatus status;
  ChallengeProviderStatus saveStatus = ChallengeProviderStatus.idle;
  String? errorMessage;
  String? saveErrorMessage;
  int? saveErrorStatusCode;
  Map<String, String> fieldErrors = const {};
  String title = '';
  String background = '';
  String description = '';
  String goal = '';
  String upvoteThreshold = '10';
  String weekStart = '';

  bool get isEditing => challengeId != null;

  /// Returns every task row, including rows marked for removal.
  List<ChallengeFormTask> get tasks => List.unmodifiable(_tasks);

  /// Returns the task rows that will be submitted.
  List<ChallengeFormTask> get activeTasks =>
      List.unmodifiable(_tasks.where((task) => !task.isRemoved));

  /// Loads existing fields and tasks for an edit form.
  Future<void> load() async {
    final id = challengeId;
    if (_disposed || id == null) return;

    final generation = ++_loadGeneration;
    status = ChallengeProviderStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await service.fetchChallenge(id);
      final challenge = Challenge.fromJson(response);
      if (_disposed || generation != _loadGeneration) return;
      if (challenge.isTeaser == true) {
        status = ChallengeProviderStatus.error;
        errorMessage = ChallengeStrings.errorNotFound;
      } else {
        title = challenge.title;
        background = challenge.background ?? '';
        description = challenge.description ?? '';
        goal = challenge.goal ?? '';
        upvoteThreshold = '${challenge.upvoteThreshold ?? 10}';
        weekStart = _dateString(challenge.weekStart);
        _tasks
          ..clear()
          ..addAll(
            (challenge.tasks ?? const [])
                .map(
                  (task) => ChallengeFormTask(
                    dayNumber: '${task.dayNumber}',
                    title: task.title,
                    description: task.description,
                  ),
                )
                .toList()
              ..sort(
                (a, b) =>
                    int.parse(a.dayNumber).compareTo(int.parse(b.dayNumber)),
              ),
          );
        status = ChallengeProviderStatus.success;
      }
    } catch (error) {
      if (_disposed || generation != _loadGeneration) return;
      status = ChallengeProviderStatus.error;
      errorMessage = _messageFor(error);
    }
    _notifyListeners();
  }

  /// Updates one writable challenge field.
  void updateField(String field, String value) {
    switch (field) {
      case 'title':
        title = value;
      case 'background':
        background = value;
      case 'description':
        description = value;
      case 'goal':
        goal = value;
      case 'upvote_threshold':
        upvoteThreshold = value;
      case 'week_start':
        weekStart = value;
      default:
        return;
    }
    _clearFieldError(field);
    _notifyListeners();
  }

  /// Adds a task using the next available day number, up to seven active rows.
  bool addTask() {
    if (_disposed || activeTasks.length >= 7) return false;
    final usedDays = activeTasks
        .map((task) => int.tryParse(task.dayNumber))
        .whereType<int>()
        .toSet();
    var day = 1;
    while (usedDays.contains(day) && day <= 7) {
      day++;
    }
    if (day > 7) return false;
    _tasks.add(
      ChallengeFormTask(dayNumber: '$day', title: '', description: ''),
    );
    fieldErrors = {...fieldErrors}..remove('tasks');
    _notifyListeners();
    return true;
  }

  /// Updates one task row without changing its position.
  void updateTask(
    int index, {
    String? dayNumber,
    String? title,
    String? description,
  }) {
    if (_disposed || index < 0 || index >= _tasks.length) return;
    _tasks[index] = _tasks[index].copyWith(
      dayNumber: dayNumber,
      title: title,
      description: description,
    );
    fieldErrors = {...fieldErrors}..remove('tasks');
    _notifyListeners();
  }

  /// Marks a task for removal on save; it can still be restored before saving.
  void removeTask(int index) {
    if (_disposed || index < 0 || index >= _tasks.length) return;
    _tasks[index] = _tasks[index].copyWith(isRemoved: true);
    fieldErrors = {...fieldErrors}..remove('tasks');
    _notifyListeners();
  }

  /// Restores a task marked for removal.
  void restoreTask(int index) {
    if (_disposed || index < 0 || index >= _tasks.length) return;
    if (activeTasks.length >= 7) return;
    _tasks[index] = _tasks[index].copyWith(isRemoved: false);
    _notifyListeners();
  }

  /// Validates and sends the complete create/PUT payload.
  Future<bool> save() async {
    if (_disposed || saveStatus == ChallengeProviderStatus.loading) {
      return false;
    }
    final errors = _validate();
    if (errors.isNotEmpty) {
      fieldErrors = errors;
      saveStatus = ChallengeProviderStatus.error;
      saveErrorMessage = null;
      _notifyListeners();
      return false;
    }

    final generation = ++_saveGeneration;
    saveStatus = ChallengeProviderStatus.loading;
    saveErrorMessage = null;
    saveErrorStatusCode = null;
    fieldErrors = const {};
    _notifyListeners();

    try {
      final body = _requestBody();
      final id = challengeId;
      if (id == null) {
        await service.createChallenge(body);
      } else {
        await service.updateChallenge(id, body);
      }
      if (_disposed || generation != _saveGeneration) return false;
      saveStatus = ChallengeProviderStatus.success;
      _notifyListeners();
      return true;
    } catch (error) {
      if (_disposed || generation != _saveGeneration) return false;
      saveStatus = ChallengeProviderStatus.error;
      saveErrorMessage = _messageFor(error);
      if (error is ChallengeApiException) {
        saveErrorStatusCode = error.statusCode;
        fieldErrors = _parseFieldErrors(error.fieldErrors);
      }
      _notifyListeners();
      return false;
    }
  }

  Map<String, dynamic> _requestBody() => {
    'title': title.trim(),
    'background': background.trim(),
    'description': description.trim(),
    'goal': goal.trim(),
    'upvote_threshold': int.tryParse(upvoteThreshold.trim()) ?? 10,
    'week_start': weekStart.trim(),
    'tasks': activeTasks
        .map(
          (task) => {
            'day_number': int.parse(task.dayNumber),
            'title': task.title.trim(),
            'description': task.description.trim(),
          },
        )
        .toList(growable: false),
  };

  Map<String, String> _validate() {
    return validateChallengeForm(
      title: title,
      background: background,
      description: description,
      goal: goal,
      upvoteThreshold: upvoteThreshold,
      weekStart: weekStart,
      tasks: activeTasks
          .map((task) => (dayNumber: task.dayNumber, title: task.title))
          .toList(growable: false),
    );
  }

  Map<String, String> _parseFieldErrors(Map<String, dynamic> errors) {
    final parsed = <String, String>{};
    for (final entry in errors.entries) {
      final message = _firstError(entry.value);
      if (message != null) parsed[entry.key] = message;
    }
    return parsed;
  }

  String? _firstError(dynamic value) {
    if (value is String) return value;
    if (value is List && value.isNotEmpty) return _firstError(value.first);
    if (value is Map && value.isNotEmpty) {
      for (final nested in value.values) {
        final message = _firstError(nested);
        if (message != null) return message;
      }
    }
    return null;
  }

  void _clearFieldError(String field) {
    if (!fieldErrors.containsKey(field)) return;
    fieldErrors = {...fieldErrors}..remove(field);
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
    _loadGeneration++;
    _saveGeneration++;
    super.dispose();
  }
}

String _dateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
