import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/widgets/team_logo.dart';
import 'package:jikgwan/features/game/data/datasources/game_remote_data_source.dart';
import 'package:jikgwan/features/game/presentation/providers/game_providers.dart';
import 'package:jikgwan/features/home/presentation/widgets/recent_game_section.dart';

import '../../../attendance/attendance_test_helpers.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

void main() {
  testWidgets(
    'shows the best performer and pitcher decisions for the latest result',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
            gameRemoteDataSourceProvider.overrideWithValue(
              const GameDummyDataSource(),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: RecentGameSection())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('최근 경기 결과'), findsOneWidget);
      expect(find.text('베스트 활약'), findsOneWidget);
      expect(find.textContaining('김민석'), findsOneWidget);
      expect(find.textContaining('이민호'), findsOneWidget);
      expect(find.byType(TeamLogo), findsNWidgets(3));
    },
  );

  testWidgets('puts MY team results first and dates the title 04.17 (금)', (
    tester,
  ) async {
    final harness = AttendanceHarness(
      games: FakeGameDataSource(
        results: [
          testResult('a', date: '2026-04-17', home: 'HH', homeName: '한화 이글스'),
          testResult(
            'b',
            date: '2026-04-17',
            home: 'NC',
            homeName: 'NC 다이노스',
            away: 'SS',
            awayName: 'SSG 랜더스',
          ),
        ],
      ),
      initialPrefs: {'favorite_team_code': 'NC'},
    );
    await harness.pump(
      tester,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: SingleChildScrollView(child: RecentGameSection()),
          ),
        ),
      ],
    );

    expect(find.text('04.17 (금)'), findsOneWidget);
    final nc = tester.getTopLeft(find.text('NC')).dy;
    final hh = tester.getTopLeft(find.text('한화')).dy;
    expect(nc, lessThan(hh));
  });
}
