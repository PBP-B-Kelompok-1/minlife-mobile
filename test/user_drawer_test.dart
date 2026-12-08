import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minlife_mobile/main.dart';
import 'package:minlife_mobile/modules/posts/ui/frontpage.dart';
import 'package:minlife_mobile/modules/users/state/session_user.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('register button matches login size and keeps its text color', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MinlifeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    final loginButton = find.widgetWithText(FilledButton, 'Login');
    final registerButton = find.widgetWithText(FilledButton, 'Register');
    expect(tester.getSize(registerButton), tester.getSize(loginButton));

    final register = tester.widget<FilledButton>(registerButton);
    final textColor = register.style!.foregroundColor!.resolve({});
    expect(
      textColor,
      Theme.of(tester.element(registerButton)).colorScheme.primary,
    );
  });

  testWidgets('shows the signed-in user avatar in the drawer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MinlifeApp());
    await tester.pumpAndSettle();

    final session = Provider.of<SessionUser>(
      tester.element(find.byType(Frontpage)),
      listen: false,
    );
    session.setUser(
      id: 'user-id',
      username: 'nara',
      isModerator: false,
      avatarUrl: 'https://example.com/avatar.png',
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('Logged in as nara'), findsOneWidget);
    final drawerAvatar = find.descendant(
      of: find.byType(Drawer),
      matching: find.byType(CircleAvatar),
    );
    expect(drawerAvatar, findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(drawerAvatar);
    expect(avatar.backgroundImage, isA<NetworkImage>());
  });
}
