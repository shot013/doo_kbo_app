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

  testWidgets('opens with the given team, counts and folded releases', (
    tester,
  ) async {
    await pump(tester, '/player-movements?team=OB');

    expect(find.text('전력 보강 현황'), findsOneWidget);
    expect(find.textContaining('2027 시즌 대비'), findsOneWidget);
    expect(find.text('영입 · 잔류'), findsOneWidget);
    expect(find.text('KT에서 이적'), findsOneWidget);
    expect(find.text('NC로 이적'), findsOneWidget);
    expect(find.text('잔류·이적 확인 중'), findsOneWidget);
    expect(find.text('방출 · 군 입대 등 1명'), findsOneWidget);
    expect(find.text('박방출 · 투수'), findsNothing);

    await tester.tap(find.text('방출 · 군 입대 등 1명'));
    await tester.pumpAndSettle();
    expect(find.text('박방출 · 투수'), findsOneWidget);
  });

  testWidgets('league view lists each move once and switches teams', (
    tester,
  ) async {
    await pump(tester, '/player-movements');

    expect(find.text('키움 → 롯데'), findsOneWidget);
    expect(find.text('롯데 → 키움'), findsNothing);
    expect(find.text('KT → 두산'), findsOneWidget);
    expect(find.text('방출 · 군 입대 등 1명'), findsNothing);

    await tester.tap(find.text('두산'));
    await tester.pumpAndSettle();
    expect(find.text('KT에서 이적'), findsOneWidget);
  });
}
