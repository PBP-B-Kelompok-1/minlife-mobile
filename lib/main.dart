import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/app/router.dart';
import 'package:minlife_mobile/modules/announcements/data/announcement_push.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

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
    return MultiProvider(
      providers: [
        Provider<CookieRequest>(create: (_) => CookieRequest()),
        Provider<ApiClient>(
          create: (context) => ApiClient(
            defaultHeaders: context.read<CookieRequest>().headers,
          ),
          dispose: (_, client) => client.close(),
        ),
        ChangeNotifierProvider<SessionUser>(create: (_) => SessionUser()),
      ],
      child: MaterialApp.router(
        title: 'Minlife Community',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messenger,
        theme: AppTheme.light(),
        localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
        supportedLocales: FlutterQuillLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }
}
