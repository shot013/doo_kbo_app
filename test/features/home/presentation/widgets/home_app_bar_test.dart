import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/providers/clock_provider.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/core/theme/app_theme.dart';
import 'package:jikgwan/core/widgets/team_logo.dart';
import 'package:jikgwan/features/ask_record/presentation/screens/ask_record_screen.dart';
import 'package:jikgwan/features/favorite_team/presentation/providers/favorite_team_providers.dart';
import 'package:jikgwan/features/home/presentation/widgets/home_app_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _now = DateTime.utc(2026, 12, 18, 12);

/// 앱처럼 하단 탭 셸(공통 앱바) 아래 HOME·기록 두 탭과 탭 밖의 기록 질문 화면을
/// 둔다. 기록 질문 화면의 버튼은 "기록 탭에서 찾아보기"처럼 기록 탭으로 `go`한다.
Future<Widget> _wrap() async {
  SharedPreferences.setMockInitialValues({});
  final sharedPreferences = await SharedPreferences.getInstance();
  final router = GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            Scaffold(appBar: const HomeAppBar(), body: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const Text('HOME 탭')),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/records',
                name: 'records',
                builder: (_, _) => const Text('기록 탭'),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AskRecordScreen.routePath,
        name: AskRecordScreen.routeName,
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.goNamed('records'),
            child: const Text('기록 질문 화면'),
          ),
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      clockProvider.overrideWithValue(() => _now),
    ],
    child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
  );
}

Future<void> _selectTeam(WidgetTester tester, String code) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(HomeAppBar)),
  );
  await container.read(favoriteTeamCodeProvider.notifier).select(code);
  await tester.pumpAndSettle();
}

void _setScreen(WidgetTester tester, {required double width, double? scale}) {
  tester.view
    ..physicalSize = Size(width * 3, 800 * 3)
    ..devicePixelRatio = 3;
  if (scale != null) tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// 폭 계산이 실제 기기와 같도록 테스트에도 앱 글꼴(Pretendard)을 올린다.
Future<void> _loadAppFont() async {
  final loader = FontLoader(AppTheme.fontFamily);
  for (final weight in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/Pretendard-$weight.otf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadAppFont);

  testWidgets('shows no team logo when no favorite team is set', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();

    expect(find.text('직관'), findsOneWidget);
    expect(find.byType(TeamLogo), findsNothing);
  });

  testWidgets('shows the favorite team logo once one is selected', (
    tester,
  ) async {
    final widget = await _wrap();
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeAppBar)),
    );
    await container.read(favoriteTeamCodeProvider.notifier).select('KT');
    await tester.pumpAndSettle();

    expect(find.byType(TeamLogo), findsOneWidget);
  });

  testWidgets('badge shows the team display name, not the code', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeAppBar)),
    );
    await container.read(favoriteTeamCodeProvider.notifier).select('OB');
    await tester.pumpAndSettle();

    expect(find.text('두산'), findsOneWidget);
    expect(find.text('OB'), findsNothing);
  });

  group('AI 질문 버튼 (KAN-171)', () {
    testWidgets('MY팀이 없으면 버튼만 오른쪽 끝(여백 16)에 둔다', (tester) async {
      _setScreen(tester, width: 390);
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();

      expect(find.text(AskRecordAppBarButton.label), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
      final button = find.byType(Ink).first;
      expect(tester.getTopRight(button).dx, 390 - 16);
      expect(tester.getSize(button).height, 36);
    });

    testWidgets('MY팀 배지 왼쪽에 사이 8로 둔다', (tester) async {
      _setScreen(tester, width: 390);
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();
      await _selectTeam(tester, 'LG');

      final inks = find.byType(Ink);
      expect(inks, findsNWidgets(2));
      final button = tester.getRect(inks.at(0));
      final badge = tester.getRect(inks.at(1));
      expect(badge.left - button.right, 8);
      expect(badge.right, 390 - 16);
    });

    testWidgets('읽어 주기 이름은 보이는 글자로 시작한다', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(AskRecordAppBarButton.semanticsLabel),
        findsOneWidget,
      );
      expect(AskRecordAppBarButton.semanticsLabel, 'AI 질문, 기록 질문 열기');
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(AskRecordAppBarButton.semanticsLabel),
        ),
        matchesSemantics(
          label: AskRecordAppBarButton.semanticsLabel,
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('누르면 기록 질문 화면이 열리고 빠른 두 번 누름은 한 번만 연다', (tester) async {
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();

      final routes = <String>[];
      await tester.tap(find.text(AskRecordAppBarButton.label));
      await tester.tap(find.text(AskRecordAppBarButton.label));
      await tester.pumpAndSettle();

      expect(find.text('기록 질문 화면'), findsOneWidget);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.popUntil((route) {
        routes.add(route.settings.name ?? '/');
        return route.isFirst;
      });
      expect(routes.where((name) => name == AskRecordScreen.routeName), [
        AskRecordScreen.routeName,
      ]);
    });

    testWidgets('기록 탭으로 간 뒤에도 버튼이 다시 열린다', (tester) async {
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();

      await tester.tap(find.text(AskRecordAppBarButton.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text('기록 질문 화면'));
      await tester.pumpAndSettle();
      expect(find.text('기록 탭'), findsOneWidget);

      _now = _now.add(const Duration(seconds: 1));
      await tester.tap(find.text(AskRecordAppBarButton.label));
      await tester.pumpAndSettle();
      expect(find.text('기록 질문 화면'), findsOneWidget);
    });

    testWidgets('알약 위아래 바깥(높이 48 안)을 눌러도 열린다', (tester) async {
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();

      final pill = tester.getRect(find.byType(Ink).first);
      await tester.tapAt(Offset(pill.center.dx, pill.top - 4));
      await tester.pumpAndSettle();
      expect(find.text('기록 질문 화면'), findsOneWidget);
    });

    testWidgets('320 폭 글자 1.3배에서도 한 줄에 다 들어간다', (tester) async {
      _setScreen(tester, width: 320, scale: 1.3);
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();
      await _selectTeam(tester, 'HT');

      expect(tester.takeException(), isNull);
      expect(find.text('KIA'), findsOneWidget);
      expect(find.text(AskRecordAppBarButton.label), findsOneWidget);
    });

    testWidgets('글자 2배여도 앱바는 1.3배에서 멈춘다', (tester) async {
      _setScreen(tester, width: 320, scale: 2);
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();
      await _selectTeam(tester, 'HT');

      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.text(AskRecordAppBarButton.label));
      final scaler = MediaQuery.textScalerOf(
        tester.element(find.text(AskRecordAppBarButton.label)),
      );
      expect(scaler.scale(text.style!.fontSize!), closeTo(13 * 1.3, 0.01));
    });

    testWidgets('그래도 자리가 모자라면 배지의 팀 이름부터 숨긴다', (tester) async {
      _setScreen(tester, width: 280, scale: 1.3);
      await tester.pumpWidget(await _wrap());
      await tester.pumpAndSettle();
      await _selectTeam(tester, 'HT');

      expect(tester.takeException(), isNull);
      expect(find.text('KIA'), findsNothing);
      expect(find.byType(TeamLogo), findsOneWidget);
      expect(find.text(AskRecordAppBarButton.label), findsOneWidget);
    });
  });
}
