import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/app/router.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const MinlifeApp());
}

class MinlifeApp extends StatelessWidget {
  const MinlifeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(
          create: (_) => ApiClient(),
          dispose: (_, client) => client.close(),
        ),
        Provider<CookieRequest>(create: (_) => CookieRequest()),
        ChangeNotifierProvider<SessionUser>(create: (_) => SessionUser()),
      ],
      child: MaterialApp.router(
        title: 'Minlife Community',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        localizationsDelegates:
            FlutterQuillLocalizations.localizationsDelegates,
        supportedLocales: FlutterQuillLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }
}
