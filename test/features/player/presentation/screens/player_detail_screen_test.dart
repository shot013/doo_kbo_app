import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/features/player/data/datasources/player_remote_data_source.dart';
import 'package:jikgwan/features/player/presentation/providers/player_providers.dart';
import 'package:jikgwan/features/player/presentation/screens/player_detail_screen.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

void main() {
  testWidgets('shows the player profile and vs-team stat section', (
    tester,
  ) async {
    // vsTeamStats/vsPitcherStats/vsBatterStats 세 섹션을 합치면 기본 테스트
    // 뷰포트보다 콘텐츠가 훨씬 길어져, 뷰포트+캐시 범위 밖의 ListView 항목은
    // Element가 아예 마운트되지 않아 find.text로 찾을 수 없다. 스크롤 없이
    // 전체를 한 번에 렌더링해서 검증할 수 있도록 뷰포트를 넉넉히 키운다.
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
          playerRemoteDataSourceProvider.overrideWithValue(
            const PlayerDummyDataSource(),
          ),
        ],
        child: const MaterialApp(home: PlayerDetailScreen(playerId: 'KT-투1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('선수 투1'), findsWidgets);
    expect(find.textContaining('kt wiz'), findsWidgets);
    expect(find.text('구단별 피안타율'), findsOneWidget);
    expect(find.text('상대 타자별 삼진율'), findsOneWidget);
    expect(find.text('상대 투수별 안타율'), findsNothing);

    // 월별 평균자책 그래프(KAN-177): 더미의 6월은 값이 튀면서 이닝이 적은 달.
    expect(find.text('월별 평균자책'), findsOneWidget);
    expect(find.text('2026 정규시즌'), findsOneWidget);
    expect(find.text('낮을수록 좋아요'), findsOneWidget);
    expect(find.text('점을 누르면 그 달의 기록을 볼 수 있어요'), findsOneWidget);
    expect(find.textContaining('빈 세모는 이닝이 적어'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp(r'^6월, 평균자책')));
    await tester.pump();
    expect(find.text('4경기 · 1²⁄₃이닝 · 5자책'), findsOneWidget);
    expect(find.text('점을 누르면 그 달의 기록을 볼 수 있어요'), findsNothing);

    // 같은 달을 다시 누르면 풀린다.
    await tester.tap(find.bySemanticsLabel(RegExp(r'^6월, 평균자책')));
    await tester.pump();
    expect(find.text('점을 누르면 그 달의 기록을 볼 수 있어요'), findsOneWidget);
  });

  testWidgets('shows the monthly batting chart for a batter', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
          playerRemoteDataSourceProvider.overrideWithValue(
            const PlayerDummyDataSource(),
          ),
        ],
        child: const MaterialApp(home: PlayerDetailScreen(playerId: 'KT-외1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('월별 타율'), findsOneWidget);
    expect(find.text('낮을수록 좋아요'), findsNothing);
    expect(find.text('빈 점은 타수가 적은 달이에요. 참고만 해 주세요.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp(r'^6월, 출전 기록 없음')));
    await tester.pump();
    expect(find.text('출전 기록이 없어요'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp(r'^7월, 타율')));
    await tester.pump();
    expect(find.text('23경기 · 87타수 31안타'), findsOneWidget);
  });
}
