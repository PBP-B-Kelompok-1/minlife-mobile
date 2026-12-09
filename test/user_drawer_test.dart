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

  testWidgets('prompts logged-out users to log in or register for people search', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MinlifeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find people in the community'));
    await tester.pumpAndSettle();

    expect(find.text('Join the community'), findsOneWidget);
    expect(
      find.text(
        'Please log in or register to find people in the community.',
      ),
      findsOneWidget,
    );
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Find people in the community'), findsNothing);
  });

  testWidgets('login choice from the people search prompt opens login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MinlifeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find people in the community'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('register choice from the people search prompt opens register', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MinlifeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find people in the community'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
  });
}
