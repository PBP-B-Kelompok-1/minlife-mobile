import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:minlife_mobile/modules/announcements/ui/announcements_page.dart';

void main() {
  testWidgets('keeps the shared app bar and page navigation visible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 760);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final queries = <Map<String, String>>[];
    final api = ApiClient(
      client: MockClient((request) async {
        final query = request.url.queryParameters;
        queries.add(query);
        final secondPage = query['page'] == '2';
        return http.Response(
          jsonEncode({
            'count': 6,
            'next': secondPage ? null : '?page=2',
            'previous': secondPage ? '?page=1' : null,
            'results': [
              for (final id in secondPage ? [6] : [1, 2, 3, 4, 5])
                {
                  'id': '$id',
                  'title': 'Announcement $id',
                  'content': 'Community update',
                  'created_at': '2026-12-07T00:00:00Z',
                  'created_at_display': '7 Dec 2026',
                },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AnnouncementsPage(repository: AnnouncementsRepository(api)),
      ),
    );
    await tester.pumpAndSettle();

    final bar = find.byType(AppBar);
    final next = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Next page',
    );
    final barBounds = tester.getRect(bar);
    final pageBounds = tester.getRect(next);
    expect(barBounds, const Rect.fromLTWH(10, 10, 400, 68));
    final shape = tester.widget<AppBar>(bar).shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(AppTheme.radius));
    expect(find.text('Page 1 of 2'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(tester.getRect(bar), barBounds);
    expect(tester.getRect(next), pageBounds);

    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(queries.last['page'], '2');
    expect(queries.last['page_size'], '5');
    expect(find.text('Announcement 6'), findsOneWidget);
    expect(find.text('Page 2 of 2'), findsOneWidget);
    expect(tester.widget<IconButton>(next).onPressed, isNull);
  });
}
