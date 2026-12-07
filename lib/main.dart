import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/app/router.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_push.dart';

final _messenger = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final push = await AnnouncementPush.initialize();
  runApp(const MinlifeApp());
  if (push == null) return;

  void openAnnouncement(String id) =>
      router.goNamed('announcement-detail', pathParameters: {'id': id});

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      push
          .listen(
            onOpen: openAnnouncement,
            onForeground: (id, title) => _messenger.currentState?.showSnackBar(
              SnackBar(
                content: Text(title),
                action: SnackBarAction(
                  label: 'View',
                  onPressed: () => openAnnouncement(id),
                ),
              ),
            ),
          )
          .catchError((Object error) {
            debugPrint('Could not start announcement notification listeners.');
          }),
    );
  });
}

class MinlifeApp extends StatelessWidget {
  const MinlifeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Minlife Community',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      theme: AppTheme.light(),
      localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
      supportedLocales: FlutterQuillLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
