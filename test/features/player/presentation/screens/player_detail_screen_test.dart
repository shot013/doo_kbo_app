import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/providers/clock_provider.dart';
import 'package:jikgwan/features/player/data/datasources/player_remote_data_source.dart';
import 'package:jikgwan/features/player/presentation/providers/player_providers.dart';
import 'package:jikgwan/features/player/presentation/screens/player_detail_screen.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

Future<void> _pumpDetail(WidgetTester tester, String playerId) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
        playerRemoteDataSourceProvider.overrideWithValue(
          const PlayerDummyDataSource(),
        ),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 19)),
      ],
      child: MaterialApp(home: PlayerDetailScreen(playerId: playerId)),
    ),
  );
  // 더미 datasource가 300ms 기다린 뒤 답한다. 로딩 카드는 움직이지 않아
  // pumpAndSettle만으로는 응답 전에 끝난다.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

/// 고른 달 줄(`9~10월  23이닝 14자책`)을 찾는다.
Finder _selected(String month, String detail) =>
    find.text('$month  $detail', findRichText: true);

void main() {
  testWidgets('투수: 위쪽 면, 월별 평균자책, 상대 기록 나눔 버튼', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1.0;

    await _pumpDetail(tester, 'KT-투1');

    expect(find.text('선수 투1'), findsOneWidget);
    expect(find.text('kt wiz · 투수 · No.1 · 23경기'), findsOneWidget);
    expect(find.text('2026 평균자책'), findsOneWidget);
    expect(find.text('3.10'), findsOneWidget);
    expect(find.text('승패'), findsOneWidget);
    expect(find.text('5승 5패'), findsOneWidget);
    expect(find.text('KT'), findsOneWidget);

    // 월별 평균자책(A5): 안내 문구 없이 가장 최근 달이 골라져 열린다.
    expect(find.text('월별 평균자책'), findsOneWidget);
    expect(find.text('낮을수록 좋아요 · 정규시즌'), findsOneWidget);
    expect(find.textContaining('점을 누르면'), findsNothing);
    expect(_selected('9~10월', '23이닝 14자책'), findsOneWidget);
    expect(find.text('이닝 적은 달'), findsOneWidget);
    expect(find.text('9.00 넘는 달'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp(r'^6월, 평균자책')));
    await tester.pump();
    expect(_selected('6월', '1²⁄₃이닝 5자책 · 이닝 적음'), findsOneWidget);

    // 같은 달을 다시 눌러도 풀리지 않는다.
    await tester.tap(find.bySemanticsLabel(RegExp(r'^6월, 평균자책')));
    await tester.pump();
    expect(_selected('6월', '1²⁄₃이닝 5자책 · 이닝 적음'), findsOneWidget);

    // 상대 기록: 처음은 구단별, 나눔 버튼으로 상대 타자별.
    expect(find.text('상대 기록'), findsOneWidget);
    expect(find.text('구단별 피안타율'), findsOneWidget);
    expect(find.text('삼성전'), findsOneWidget);
    await tester.tap(find.text('상대 타자별'));
    await tester.pumpAndSettle();
    expect(find.text('상대 타자별 삼진율'), findsOneWidget);
    expect(find.text('구단별 피안타율'), findsNothing);
    expect(find.text('선수 포1 · 5타수 3삼진'), findsWidgets);
    expect(find.text('60.0%'), findsWidgets);
  });

  testWidgets('타자: 월별 타율과 상대 투수별', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1.0;

    await _pumpDetail(tester, 'KT-외1');

    expect(find.text('월별 타율'), findsOneWidget);
    expect(find.text('정규시즌'), findsOneWidget);
    expect(_selected('9~10월', '61타수 16안타'), findsOneWidget);
    expect(find.text('타수 적은 달'), findsOneWidget);
    expect(find.textContaining('넘는 달'), findsNothing);

    await tester.tap(find.bySemanticsLabel(RegExp(r'^6월, 출전 기록 없음')));
    await tester.pump();
    expect(_selected('6월', '출전 기록이 없어요'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp(r'^7월, 타율')));
    await tester.pump();
    expect(_selected('7월', '87타수 31안타'), findsOneWidget);

    expect(find.text('구단별 안타율'), findsOneWidget);
    await tester.tap(find.text('상대 투수별'));
    await tester.pumpAndSettle();
    expect(find.text('상대 투수별 안타율'), findsOneWidget);
  });

  testWidgets('내려 보면 위쪽 면이 접히고 앱 바에 이름과 큰 기록이 보인다', (tester) async {
    await _pumpDetail(tester, 'KT-투1');

    final collapsed = find.text('선수 투1  평균자책 3.10', findRichText: true);
    expect(collapsed, findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(collapsed, findsOneWidget);
  });
}
