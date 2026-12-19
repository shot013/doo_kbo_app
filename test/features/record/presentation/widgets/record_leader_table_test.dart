import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/features/player/presentation/screens/player_detail_screen.dart';
import 'package:jikgwan/features/record/domain/entities/batter_record.dart';
import 'package:jikgwan/features/record/domain/entities/pitcher_record.dart';
import 'package:jikgwan/features/record/presentation/widgets/batter_record_table.dart';
import 'package:jikgwan/features/record/presentation/widgets/pitcher_record_table.dart';
import 'package:jikgwan/features/record/presentation/widgets/record_leader_table.dart';

PitcherRecord _pitcher(int rank, int? playerId, {String name = '폰세'}) =>
    PitcherRecord(
      rank: rank,
      playerId: playerId,
      playerName: name,
      teamCode: 'KT',
      teamName: 'kt wiz',
      era: '3.11',
      games: 30,
      wins: 13,
      losses: 10,
      saves: 0,
    );

Widget _app(Widget table, {double width = 360, double textScale = 1}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            // 기록 탭과 같은 화면 좌우 여백 16 (카드 가로 여백 0).
            width: width - 32,
            child: SingleChildScrollView(child: table),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('선수 상세가 있는 줄만 화살표를 보인다', (tester) async {
    await tester.pumpWidget(
      _app(PitcherRecordTable(records: [_pitcher(1, 1), _pitcher(6, null)])),
    );

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byType(InkWell), findsNWidgets(2));
  });

  testWidgets('선수 상세가 없는 줄을 누르면 창 대신 스낵바를 띄운다', (tester) async {
    await tester.pumpWidget(
      _app(PitcherRecordTable(records: [_pitcher(6, null, name: '로드리게스')])),
    );

    await tester.tap(find.text('로드리게스'));
    await tester.pump();
    await tester.tap(find.text('로드리게스'));
    await tester.pump();

    expect(find.text(recordNoDetailMessage), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('선수 ID가 없습니다'), findsNothing);
  });

  testWidgets('빠르게 두 번 눌러도 선수 상세는 한 번만 열린다', (tester) async {
    var opened = 0;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              Scaffold(body: PitcherRecordTable(records: [_pitcher(1, 7)])),
        ),
        GoRoute(
          path: PlayerDetailScreen.routePath,
          name: PlayerDetailScreen.routeName,
          builder: (context, state) {
            return _CountOnBuild(
              onFirstBuild: () => opened++,
              child: Text('상세 ${state.pathParameters['id']}'),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.tap(find.text('폰세'));
    await tester.tap(find.text('폰세'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('상세 7'), findsOneWidget);
    expect(opened, 1);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('폰세'));
    await tester.pumpAndSettle();
    expect(opened, 2);
  });

  testWidgets('선수 줄은 버튼 하나로 읽고, 상세 없는 줄은 끝에 준비 중을 붙인다', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(PitcherRecordTable(records: [_pitcher(6, null, name: '로드리게스')])),
    );

    expect(
      find.bySemanticsLabel(
        '6위, 로드리게스, KT, 평균자책 3.11, 13승 10패, 세이브 0, 상세 기록 준비 중',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('320dp·360dp와 가장 큰 글자에서도 넘치지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (width, scale) in [
      for (final w in [320.0, 360.0])
        for (final s in [1.0, 1.3, 2.0]) (w, s),
    ]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(
        _app(
          PitcherRecordTable(
            records: [
              const PitcherRecord(
                rank: 1,
                playerId: 1,
                playerName: '벨라스케즈벨라스케즈',
                teamCode: 'LT',
                teamName: '롯데 자이언츠',
                era: '10.80',
                games: 30,
                wins: 20,
                losses: 10,
                saves: 40,
              ),
              _pitcher(20, null, name: '로드리게스'),
            ],
          ),
          width: width,
          textScale: scale,
        ),
      );
      expect(tester.takeException(), isNull, reason: '$width dp, $scale');

      await tester.pumpWidget(
        _app(
          const BatterRecordTable(
            records: [
              BatterRecord(
                rank: 10,
                playerId: 1,
                playerName: '레이예스레이예스',
                teamCode: 'LT',
                teamName: '롯데 자이언츠',
                avg: '0.345',
                games: 144,
                homeRuns: 50,
                rbi: 158,
              ),
            ],
          ),
          width: width,
          textScale: scale,
        ),
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'batter $width dp, $scale',
      );
    }
  });
}

class _CountOnBuild extends StatefulWidget {
  const _CountOnBuild({required this.onFirstBuild, required this.child});

  final VoidCallback onFirstBuild;
  final Widget child;

  @override
  State<_CountOnBuild> createState() => _CountOnBuildState();
}

class _CountOnBuildState extends State<_CountOnBuild> {
  @override
  void initState() {
    super.initState();
    widget.onFirstBuild();
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: widget.child);
}
