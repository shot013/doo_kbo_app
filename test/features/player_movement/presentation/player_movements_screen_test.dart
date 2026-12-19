import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/features/player_movement/data/datasources/player_movement_remote_data_source.dart';
import 'package:jikgwan/features/player_movement/data/models/player_movement_model.dart';
import 'package:jikgwan/features/player_movement/presentation/providers/player_movement_providers.dart';
import 'package:jikgwan/features/player_movement/presentation/screens/player_movements_screen.dart';

import '../../attendance/attendance_test_helpers.dart';
import '../movement_fixtures.dart';

class FakeMovements implements PlayerMovementRemoteDataSource {
  FakeMovements(this.data);

  final PlayerMovementsModel data;

  @override
  Future<PlayerMovementsModel> getPlayerMovements({int? seasonYear}) async =>
      data;
}

final _routes = [
  GoRoute(
    path: PlayerMovementsScreen.routePath,
    name: PlayerMovementsScreen.routeName,
    builder: (context, state) => PlayerMovementsScreen(
      initialTeamCode: state.uri.queryParameters['team'],
    ),
  ),
];

void main() {
  Future<void> pump(WidgetTester tester, String location) async {
    await AttendanceHarness().pump(
      tester,
      routes: _routes,
      initialLocation: location,
      overrides: [
        playerMovementRemoteDataSourceProvider.overrideWithValue(
          FakeMovements(sampleMovements()),
        ),
      ],
    );
  }

  testWidgets('team view shows every kind without folding', (tester) async {
    await pump(tester, '/player-movements?team=OB');

    expect(find.text('전력 보강 현황'), findsOneWidget);
    expect(find.textContaining('두산 스토브리그 · '), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^영입 \d+ · 잔류 \d+ · 이탈 \d+$')),
      findsOneWidget,
    );
    expect(find.text('영입 · 잔류'), findsOneWidget);
    expect(find.textContaining('KT에서 이적 · '), findsOneWidget);
    expect(find.textContaining('NC로 이적 · '), findsOneWidget);
    expect(find.textContaining('잔류·이적 확인 중 · '), findsOneWidget);
    expect(find.textContaining('소속선수 추가 등록 · '), findsOneWidget);
    expect(find.textContaining('방출 · 군 입대 등'), findsNothing);
    // FA 자격 취득이 맨 위 묶음.
    expect(find.text('FA 자격 취득'), findsOneWidget);
    expect(find.text('1명 · 수에는 안 셈'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('양자격 투수', findRichText: true)).dy,
      lessThan(tester.getTopLeft(find.text('영입 · 잔류')).dy),
    );
    await tester.scrollUntilVisible(
      find.text('박방출 투수', findRichText: true),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('박방출 투수', findRichText: true), findsOneWidget);
    expect(find.textContaining('자유계약선수 · '), findsOneWidget);
  });

  testWidgets('kind chips narrow the team lists', (tester) async {
    await pump(tester, '/player-movements?team=OB');

    await tester.tap(find.text('등록·복귀'));
    await tester.pumpAndSettle();
    expect(find.text('로등록 투수', findRichText: true), findsOneWidget);
    expect(find.textContaining('KT에서 이적 · '), findsNothing);
    expect(find.text('아직 이탈 소식이 없어요'), findsOneWidget);
    // 위쪽 면의 수는 종류와 관계없이 그대로다.
    expect(find.textContaining('영입 2 · '), findsOneWidget);
  });

  testWidgets('league view lists the last 7 days once and switches teams', (
    tester,
  ) async {
    await pump(tester, '/player-movements');

    expect(
      find.text('최근 7일 (11.22 ~ 11.28) 이동이에요. 그 전 소식은 구단을 골라 보세요.'),
      findsOneWidget,
    );
    expect(find.textContaining('KT → 두산 · '), findsOneWidget);
    expect(find.textContaining('두산 → KT · '), findsNothing);
    expect(find.textContaining('두산 소속선수 추가 등록 · '), findsOneWidget);
    expect(find.textContaining('두산 치료·재활명단 · '), findsOneWidget);
    expect(find.textContaining('LG FA 자격취득 · '), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('LG FA 자격취득 · ')).dy,
      lessThan(tester.getTopLeft(find.textContaining('두산 소속선수 추가 등록 · ')).dy),
    );
    // 11.21 트레이드와 11.20 키움→롯데는 7일 밖.
    expect(find.textContaining('NC → 두산 · '), findsNothing);
    expect(find.textContaining('키움 → 롯데 · '), findsNothing);

    await tester.tap(find.text('군 입대'));
    await tester.pumpAndSettle();
    expect(find.text('최근 7일 동안 이동이 없어요'), findsOneWidget);

    await tester.tap(find.text('두산'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('모든 이동'));
    await tester.pumpAndSettle();
    expect(find.textContaining('KT에서 이적 · '), findsOneWidget);
  });
}
