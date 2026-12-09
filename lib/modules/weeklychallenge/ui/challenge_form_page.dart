import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/weeklychallenge/challenge_strings.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_form_provider.dart';
import 'package:minlife_mobile/modules/weeklychallenge/state/challenge_provider_status.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/error_state.dart';
import 'package:minlife_mobile/modules/weeklychallenge/widgets/loading_indicator.dart';

/// Creates or edits a complete Weekly Challenge.
class ChallengeFormPage extends StatelessWidget {
  /// Creates the challenge form screen.
  const ChallengeFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChallengeFormProvider>();
    final Widget body;
    switch (provider.status) {
      case ChallengeProviderStatus.idle:
      case ChallengeProviderStatus.loading:
        body = const LoadingIndicator();
      case ChallengeProviderStatus.error:
        body = ErrorState(
          message: provider.errorMessage ?? ChallengeStrings.errorGeneric,
          onRetry: provider.load,
        );
      case ChallengeProviderStatus.success:
        body = _ChallengeForm(provider: provider);
    }

    return BasePage(
      appBar: AppBar(
        title: Text(
          provider.isEditing
              ? ChallengeStrings.editTitle
              : ChallengeStrings.createTitle,
        ),
      ),
      body: body,
    );
  }
}

class _ChallengeForm extends StatelessWidget {
  const _ChallengeForm({required this.provider});

  final ChallengeFormProvider provider;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ChallengeStrings.moderatorOnly),
          const SizedBox(height: 8),
          Text(
            provider.isEditing
                ? ChallengeStrings.editIntro
                : ChallengeStrings.createIntro,
          ),
          const SizedBox(height: 20),
          Text(
            ChallengeStrings.infoSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          _textField(
            field: 'title',
            label: ChallengeStrings.fieldTitle,
            value: provider.title,
            provider: provider,
            maxLength: 150,
          ),
          _textField(
            field: 'background',
            label: ChallengeStrings.fieldBackground,
            value: provider.background,
            provider: provider,
            maxLines: 3,
          ),
          _textField(
            field: 'description',
            label: ChallengeStrings.fieldDescription,
            value: provider.description,
            provider: provider,
            maxLines: 3,
          ),
          _textField(
            field: 'goal',
            label: ChallengeStrings.fieldGoal,
            value: provider.goal,
            provider: provider,
            maxLines: 3,
          ),
          _textField(
            field: 'upvote_threshold',
            label: ChallengeStrings.fieldThreshold,
            value: provider.upvoteThreshold,
            provider: provider,
            keyboardType: TextInputType.number,
          ),
          _textField(
            field: 'week_start',
            label: ChallengeStrings.fieldWeekStart,
            value: provider.weekStart,
            provider: provider,
            helperText: ChallengeStrings.durationNote,
          ),
          const SizedBox(height: 16),
          Text(
            ChallengeStrings.tasksSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(ChallengeStrings.tasksNote),
          if (provider.fieldErrors['tasks'] != null) ...[
            const SizedBox(height: 4),
            Text(
              provider.fieldErrors['tasks']!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          for (var index = 0; index < provider.tasks.length; index++)
            _TaskEditor(
              key: ValueKey('challenge-task-$index'),
              provider: provider,
              index: index,
              task: provider.tasks[index],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () {
                if (!provider.addTask()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ChallengeStrings.validationMaxTasks),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.add),
              label: Text(ChallengeStrings.addTask),
            ),
          ),
          if (provider.saveErrorMessage != null) ...[
            const SizedBox(height: 12),
            ErrorState(
              message: provider.saveErrorMessage!,
              onRetry: () => _save(context),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: provider.saveStatus == ChallengeProviderStatus.loading
                ? null
                : () => _save(context),
            icon: provider.saveStatus == ChallengeProviderStatus.loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              provider.isEditing
                  ? ChallengeStrings.saveChanges
                  : ChallengeStrings.saveChallenge,
            ),
          ),
          TextButton(
            onPressed: () => context.pop(),
            child: Text(ChallengeStrings.cancel),
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required String field,
    required String label,
    required String value,
    required ChallengeFormProvider provider,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
    String? helperText,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: ValueKey('challenge-field-$field'),
      initialValue: value,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      onChanged: (value) => provider.updateField(field, value),
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        errorText: provider.fieldErrors[field],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
      ),
    ),
  );

  Future<void> _save(BuildContext context) async {
    final saved = await provider.save();
    if (!context.mounted) return;
    final statusCode = provider.saveErrorStatusCode;
    if (!saved &&
        (statusCode == 401 || statusCode == 403) &&
        !context.read<CookieRequest>().loggedIn) {
      await context.pushNamed('login');
      return;
    }
    if (!saved) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(ChallengeStrings.savedSuccess)));
    context.pop(true);
  }
}

class _TaskEditor extends StatelessWidget {
  const _TaskEditor({
    required this.provider,
    required this.index,
    required this.task,
    super.key,
  });

  final ChallengeFormProvider provider;
  final int index;
  final ChallengeFormTask task;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: task.isRemoved
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ChallengeStrings.taskRemovedNote),
                  TextButton(
                    onPressed: () => provider.restoreTask(index),
                    child: Text(ChallengeStrings.restoreTask),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ChallengeStrings.taskLabel(index + 1),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('task-day-$index'),
                    initialValue: task.dayNumber,
                    keyboardType: TextInputType.number,
                    onChanged: (value) =>
                        provider.updateTask(index, dayNumber: value),
                    decoration: InputDecoration(
                      labelText: ChallengeStrings.fieldTaskDay,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('task-title-$index'),
                    initialValue: task.title,
                    maxLength: 150,
                    onChanged: (value) =>
                        provider.updateTask(index, title: value),
                    decoration: InputDecoration(
                      labelText: ChallengeStrings.fieldTaskTitle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('task-description-$index'),
                    initialValue: task.description,
                    maxLines: 3,
                    onChanged: (value) =>
                        provider.updateTask(index, description: value),
                    decoration: InputDecoration(
                      labelText: ChallengeStrings.fieldTaskDescription,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () => provider.removeTask(index),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(ChallengeStrings.removeTask),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
