import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/features/record/domain/entities/batter_record.dart';
import 'package:jikgwan/features/record/domain/entities/pitcher_record.dart';
import 'package:jikgwan/features/record/presentation/providers/record_providers.dart';
import 'package:jikgwan/features/record/presentation/screens/record_section.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/data/models/standing_model.dart';
import 'package:jikgwan/features/standing/presentation/providers/standing_providers.dart';

class _FakeBatters extends BatterRecordListNotifier {
  _FakeBatters(this._records);

  final List<BatterRecord> _records;

  @override
  Future<List<BatterRecord>> build() async => _records;
}

class _FailingBatters extends BatterRecordListNotifier {
  @override
  Future<List<BatterRecord>> build() async => throw Exception('boom');
}

class _NoPitchers extends PitcherRecordListNotifier {
  @override
  Future<List<PitcherRecord>> build() async => const [];
}

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

class _FakeStandings implements StandingRemoteDataSource {
  const _FakeStandings();

  @override
  Future<List<StandingModel>> getStandings({int? seasonYear}) async => const [
    StandingModel(
      seasonYear: 2026,
      teamCode: 'LG',
      teamName: 'LG 트윈스',
      rank: 1,
      gamesPlayed: 1,
      wins: 1,
      losses: 0,
      draws: 0,
      winRate: '1.000',
      gamesBehind: '0.0',
      streak: null,
      last10: null,
      homeRecord: null,
      awayRecord: null,
    ),
  ];
}

Future<void> _pump(WidgetTester tester, BatterRecordListNotifier notifier) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        batterRecordListProvider.overrideWith(() => notifier),
        pitcherRecordListProvider.overrideWith(_NoPitchers.new),
        networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
        standingRemoteDataSourceProvider.overrideWithValue(
          const _FakeStandings(),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: RecordSection())),
    ),
  );
}

void main() {
  testWidgets('위쪽 면에 시즌과 타자·투수, 표 위에 순위 제목 (안내 문구 없음)', (tester) async {
    await _pump(
      tester,
      _FakeBatters(const [
        BatterRecord(
          rank: 1,
          playerId: 1,
          playerName: '양의지',
          teamCode: 'OB',
          teamName: '두산 베어스',
          avg: '.352',
          games: 120,
          homeRuns: 20,
          rbi: 89,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026 정규시즌'), findsOneWidget);
    expect(find.text('타자'), findsOneWidget);
    expect(find.text('투수'), findsOneWidget);
    expect(find.text('타율 순위'), findsOneWidget);
    expect(find.text('양의지'), findsOneWidget);
    expect(find.text('두산'), findsOneWidget);
    expect(find.textContaining('누르면'), findsNothing);
    expect(find.text('기록 질문하기'), findsNothing);
  });

  testWidgets('투수를 누르면 평균자책 순위로 바뀐다', (tester) async {
    await _pump(tester, _FakeBatters(const []));
    await tester.pumpAndSettle();

    await tester.tap(find.text('투수'));
    await tester.pumpAndSettle();

    expect(find.text('평균자책 순위'), findsOneWidget);
    expect(find.text('타율 순위'), findsNothing);
  });

  testWidgets('기록 0건이면 빈 상태 문구', (tester) async {
    await _pump(tester, _FakeBatters(const []));
    await tester.pumpAndSettle();

    expect(find.text(RecordSection.emptyMessage), findsOneWidget);
  });

  testWidgets('오류면 다시 시도 카드', (tester) async {
    await _pump(tester, _FailingBatters());
    // Riverpod 기본 재시도가 끝날 때까지 기다린다.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(minutes: 1));
    }
    await tester.pumpAndSettle();

    expect(find.text('기록을 불러오지 못했어요'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });
}
