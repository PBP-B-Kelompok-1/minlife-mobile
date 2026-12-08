import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/modules/journal/ui/journal_editor_page.dart';
import 'package:minlife_mobile/modules/journal/ui/journal_page.dart';

final journalRoutes = <RouteBase>[
  GoRoute(
    name: 'journal',
    path: '/journal',
    builder: (context, state) => const JournalPage(),
  ),
  GoRoute(
    name: 'journal-edit',
    path: '/journal/:date/edit',
    builder: (context, state) =>
        JournalEditorPage(date: state.pathParameters['date']!),
  ),
];