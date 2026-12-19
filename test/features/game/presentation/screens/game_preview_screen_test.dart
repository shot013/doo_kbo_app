import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/widgets/recent_form_badge.dart';
import 'package:jikgwan/features/game/data/datasources/game_remote_data_source.dart';
import 'package:jikgwan/features/game/presentation/providers/game_providers.dart';
import 'package:jikgwan/features/game/presentation/screens/game_preview_screen.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
      gameRemoteDataSourceProvider.overrideWithValue(
        const GameDummyDataSource(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

/// 더미 데이터의 지연(300ms)과 오류 재시도를 넘기고, 긴 목록이 다 보이게 화면을
/// 키운다. 불러오는 동안의 회색 카드는 움직이지 않아 pumpAndSettle만으로는
/// 기다리지 않는다.
Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_wrap(child));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(minutes: 1));
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows team comparison and pitcher matchup for a known game', (
    tester,
  ) async {
    await _pump(
      tester,
      const GamePreviewScreen(
        gameId: '20260713OBLG0',
        matchup: (
          homeTeamCode: 'LG',
          homeTeamVisibleName: 'LG',
          awayTeamCode: 'OB',
          awayTeamVisibleName: '두산',
          headLabel: '07.13 (월) · 잠실',
          startTime: '18:30',
        ),
      ),
    );

    expect(find.text('팀 전력비교'), findsOneWidget);
    expect(find.text('선발투수 매치업'), findsOneWidget);
    expect(find.text('우완 정통파'), findsOneWidget);
    expect(find.text('이민호'), findsOneWidget);
    expect(find.text('곽빈'), findsOneWidget);
    expect(find.text('07.13 (월) · 잠실'), findsOneWidget);
    expect(find.text('18:30'), findsOneWidget);
    // 최근 5경기는 승패 칸, 원정(두산)이 왼쪽.
    expect(find.byType(RecentFormBadge), findsNWidgets(10));
    expect(
      tester.getCenter(find.text('두산')).dx,
      lessThan(tester.getCenter(find.text('LG').first).dx),
    );
  });

  testWidgets('shows a friendly message when no preview exists yet', (
    tester,
  ) async {
    await _pump(tester, const GamePreviewScreen(gameId: 'unknown'));

    expect(find.text('아직 이 경기의 프리뷰 정보가 없습니다.'), findsOneWidget);
  });
}
