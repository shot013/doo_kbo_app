import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/theme/app_colors.dart';
import 'package:jikgwan/core/widgets/app_bottom_nav.dart';

void main() {
  testWidgets('shows all five tab names and marks the current tab', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/b',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              Scaffold(body: AppBottomNav(navigationShell: shell)),
          branches: [
            for (final path in ['/a', '/b', '/c', '/d', '/e'])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (context, state) => const SizedBox.shrink(),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    for (final label in ['홈', '나의 직관', '순위', '기록', '선수']) {
      expect(find.text(label), findsOneWidget);
    }
    final active = tester.widget<Text>(find.text('나의 직관'));
    expect(active.style?.color, AppColors.textPrimary);
    expect(active.style?.fontWeight, FontWeight.w700);
    final inactive = tester.widget<Text>(find.text('순위'));
    expect(inactive.style?.color, AppColors.textMuted);

    await tester.tap(find.text('순위'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('순위')).style?.fontWeight,
      FontWeight.w700,
    );
  });
}
