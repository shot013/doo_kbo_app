import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/features/attendance/data/models/attendance_record_model.dart';
import 'package:jikgwan/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:jikgwan/features/attendance/domain/entities/attendance_record.dart';
import 'package:jikgwan/features/attendance/presentation/screens/add_attendance_screen.dart';
import 'package:jikgwan/features/attendance/presentation/screens/my_attendance_screen.dart';
import 'package:jikgwan/features/game/data/models/game_model.dart';
import 'package:jikgwan/features/home/presentation/screens/home_body.dart';
import 'package:jikgwan/features/player_movement/data/models/player_movement_model.dart';
import 'package:jikgwan/features/player_movement/presentation/providers/player_movement_providers.dart';
import 'package:jikgwan/features/player_movement/presentation/screens/player_movements_screen.dart';
import 'package:jikgwan/features/record/data/datasources/record_remote_data_source.dart';
import 'package:jikgwan/features/record/data/models/batter_record_model.dart';
import 'package:jikgwan/features/record/data/models/pitcher_record_model.dart';
import 'package:jikgwan/features/record/presentation/providers/record_providers.dart';
import 'package:jikgwan/features/team/data/datasources/team_remote_data_source.dart';
import 'package:jikgwan/features/team/data/models/team_detail_model.dart';
import 'package:jikgwan/features/team/data/models/team_summary_model.dart';
import 'package:jikgwan/features/team/presentation/providers/team_providers.dart';
import 'package:jikgwan/features/team/presentation/screens/team_detail_screen.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import 'package:jikgwan/features/usage_metrics/presentation/usage_tracker.dart';

import '../../../../support/team_fixtures.dart';
import '../../../attendance/attendance_test_helpers.dart';
import '../../../player_movement/movement_fixtures.dart';
import '../../../player_movement/presentation/player_movements_screen_test.dart'
    show FakeMovements;

class _FakeTeams implements TeamRemoteDataSource {
  @override
  Future<List<TeamSummaryModel>> getTeams() async => [
    TeamSummaryModel.fromJson(
      teamSummaryJson(teamCode: 'LG', teamName: 'LG 트윈스', rank: 1),
    ),
    TeamSummaryModel.fromJson(
      teamSummaryJson(teamCode: 'HH', teamName: '한화 이글스', rank: 2),
    ),
    TeamSummaryModel.fromJson(
      teamSummaryJson(teamCode: 'SK', teamName: 'SSG 랜더스', rank: 3),
    ),
    TeamSummaryModel.fromJson(
      teamSummaryJson(
        teamCode: 'OB',
        teamName: '두산 베어스',
        rank: 4,
        wins: 74,
        losses: 67,
        draws: 3,
        winRate: '0.525',
        gamesBehind: '11.0',
      ),
    ),
  ];

  @override
  Future<TeamDetailModel> getTeamDetail(String code) =>
      throw UnimplementedError();
}

class _FakeRecords implements RecordRemoteDataSource {
  _FakeRecords({this.empty = false});

  final bool empty;
  final requestedLimits = <int?>[];

  @override
  Future<List<BatterRecordModel>> getBatterRecords({
    int? seasonYear,
    int? limit,
  }) async {
    requestedLimits.add(limit);
    if (empty) return const [];
    return const [
      BatterRecordModel(
        rank: 1,
        playerId: null,
        playerName: '김타율',
        teamCode: 'SS',
        teamName: '삼성 라이온즈',
        avg: '0.342',
        games: 140,
        homeRuns: 20,
        rbi: 90,
      ),
    ];
  }

  @override
  Future<List<PitcherRecordModel>> getPitcherRecords({
    int? seasonYear,
    int? limit,
  }) async {
    if (empty) return const [];
    return const [
      PitcherRecordModel(
        rank: 1,
        playerId: null,
        playerName: '박자책',
        teamCode: 'HH',
        teamName: '한화 이글스',
        era: '2.31',
        games: 30,
        wins: 17,
        losses: 5,
        saves: 0,
      ),
    ];
  }
}

class _RecordingTracker extends UsageTracker {
  _RecordingTracker() : super.disabled();

  final actions = <String>[];

  @override
  void action(String name, [Map<String, Object?>? params]) =>
      actions.add('$name:${params?['card']}');
}

final _routes = [
  GoRoute(
    path: '/',
    builder: (context, state) => const Scaffold(body: HomeBody()),
  ),
  GoRoute(
    path: MyAttendanceScreen.routePath,
    name: MyAttendanceScreen.routeName,
    builder: (context, state) => const Text('my attendance tab'),
    routes: [
      GoRoute(
        path: AddAttendanceScreen.routePath,
        name: AddAttendanceScreen.routeName,
        builder: (context, state) => const Text('add screen'),
      ),
    ],
  ),
  GoRoute(
    path: '/records',
    name: 'records',
    builder: (context, state) => const Text('records tab'),
  ),
  GoRoute(
    path: PlayerMovementsScreen.routePath,
    name: PlayerMovementsScreen.routeName,
    builder: (context, state) =>
        Text('movements:${state.uri.queryParameters['team']}'),
  ),
  GoRoute(
    path: TeamDetailScreen.routePath,
    name: TeamDetailScreen.routeName,
    builder: (context, state) => Text('team:${state.pathParameters['code']}'),
  ),
];

/// 개막 일정을 정해 둘 수 있는 경기 데이터 소스.
class _Games extends FakeGameDataSource {
  _Games({super.results, this.opening = const []});

  final List<GameModel> opening;

  @override
  Future<List<GameModel>> getSeasonOpeningGames(int seasonYear) async =>
      opening;
}

/// 2026-11-08 한국시리즈 끝 경기(LG 승). 테스트의 오늘은 2026-11-28이라 비시즌.
final _ksFinal = [
  testResult(
    '20261108LGSS0',
    date: '2026-11-08',
    home: 'SS',
    homeName: '삼성 라이온즈',
    away: 'LG',
    awayName: 'LG 트윈스',
    homeScore: 2,
    awayScore: 4,
  ),
];

final _offseasonGames = _Games(results: _ksFinal);

Map<String, Object> _stored(List<AttendanceRecord> records) => {
  AttendanceRepositoryImpl.storageKey: jsonEncode({
    'schemaVersion': 1,
    'records': [
      for (final record in records)
        AttendanceRecordModel.fromEntity(record).toJson(),
    ],
  }),
};

void main() {
  late _RecordingTracker tracker;
  late _FakeRecords records;

  Future<AttendanceHarness> pump(
    WidgetTester tester, {
    FakeGameDataSource? games,
    Map<String, Object> prefs = const {},
    bool emptyRecords = false,
    PlayerMovementsModel? movements,
  }) async {
    tracker = _RecordingTracker();
    records = _FakeRecords(empty: emptyRecords);
    final harness = AttendanceHarness(
      games: games ?? _offseasonGames,
      initialPrefs: prefs,
    );
    await harness.pump(
      tester,
      routes: _routes,
      overrides: [
        teamRemoteDataSourceProvider.overrideWithValue(_FakeTeams()),
        recordRemoteDataSourceProvider.overrideWithValue(records),
        usageTrackerProvider.overrideWithValue(tracker),
        playerMovementRemoteDataSourceProvider.overrideWithValue(
          FakeMovements(
            movements ??
                const PlayerMovementsModel(
                  seasonYear: 2027,
                  lastScrapedAt: null,
                  movements: [],
                ),
          ),
        ),
      ],
    );
    return harness;
  }

  testWidgets('shows the season home while a game finished within 7 days', (
    tester,
  ) async {
    await pump(
      tester,
      games: FakeGameDataSource(results: [testResult('20261126OBLG0')]),
    );

    expect(find.textContaining('최근 경기 결과'), findsWidgets);
    expect(find.text('2026 시즌 결산'), findsNothing);
  });

  testWidgets('first-time user sees the league review and empty attendance', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('11.28 (토)'), findsOneWidget);
    expect(find.text('2026 시즌 결산'), findsOneWidget);
    expect(find.text('2026 한국시리즈 우승'), findsOneWidget);
    expect(find.text('LG 트윈스'), findsOneWidget);
    expect(find.text('한화'), findsOneWidget);
    expect(find.text('두산'), findsNothing);
    expect(find.text('올해 다녀온 경기가 있나요?'), findsOneWidget);
    expect(find.text('2026 시즌 1위'), findsOneWidget);
    expect(find.text('.342'), findsOneWidget);
    expect(find.text('김타율 · 삼성'), findsWidgets);
    expect(records.requestedLimits, [100]);

    await tester.tap(find.text('지난 직관 기록하기'));
    await tester.pumpAndSettle();
    expect(find.text('add screen'), findsOneWidget);
    expect(tracker.actions, ['home_card_tap:attendance_add']);
  });

  testWidgets('favorite team sees its review and attendance summary', (
    tester,
  ) async {
    await pump(
      tester,
      prefs: {
        'favorite_team_code': 'OB',
        ..._stored([
          AttendanceRecord.create(
            id: 'a',
            game: attendanceGame('20260927OBLG0', date: '2026-09-27'),
            source: AttendanceRecordSource.summary,
            now: DateTime.utc(2026, 9, 27),
          ),
        ]),
      },
    );

    expect(find.text('MY팀 2026 결산'), findsOneWidget);
    expect(find.text('4위 · 게임차 11.0'), findsOneWidget);
    expect(find.text('74승 67패 3무'), findsOneWidget);
    expect(find.text('승률 .525'), findsOneWidget);
    expect(find.text('나의 직관 2026'), findsOneWidget);
    expect(find.text('1경기'), findsOneWidget);
    expect(find.text('0승 1패'), findsOneWidget);

    await tester.tap(find.text('두산 베어스'));
    await tester.pumpAndSettle();
    expect(find.text('team:OB'), findsOneWidget);
    expect(tracker.actions, ['home_card_tap:team_review']);
  });

  testWidgets('hides the leaders card without records and opens records', (
    tester,
  ) async {
    await pump(tester, emptyRecords: true);

    expect(find.text('2026 시즌 1위'), findsNothing);
  });

  testWidgets('leaders card opens the records tab', (tester) async {
    await pump(tester);

    await tester.tap(find.text('기록 전체 보기'));
    await tester.pumpAndSettle();
    expect(find.text('records tab'), findsOneWidget);
    expect(tracker.actions, ['home_card_tap:season_leaders']);
  });

  testWidgets('no movements or schedule hides the stove card and countdown', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('전력 보강 현황'), findsNothing);
    expect(find.textContaining('개막까지'), findsNothing);
  });

  testWidgets('favorite team sees its stove league card and countdown', (
    tester,
  ) async {
    await pump(
      tester,
      games: _Games(
        results: _ksFinal,
        opening: [
          testGame(
            '20270327LGOB0',
            date: '2027-03-27',
            home: 'OB',
            homeName: '두산 베어스',
            away: 'LG',
            awayName: 'LG 트윈스',
          ),
        ],
      ),
      prefs: {'favorite_team_code': 'OB'},
      movements: sampleMovements(),
    );

    expect(find.text('2027 개막까지 '), findsOneWidget);
    expect(find.text('D-119'), findsOneWidget);
    expect(find.text('3.27 (토) 두산 vs LG'), findsOneWidget);
    expect(find.text('전력 보강 현황'), findsOneWidget);
    expect(find.text('영입 2'), findsOneWidget);
    expect(find.text('잔류 1'), findsOneWidget);
    expect(find.text('이탈 2'), findsOneWidget);
    expect(find.text('KT에서 이적'), findsOneWidget);
    expect(find.text('소속선수 추가 등록'), findsOneWidget);
    expect(find.text('치료·재활명단'), findsOneWidget);
    expect(find.text('1명 · 양자격'), findsOneWidget);

    await tester.tap(find.text('전체 구단 현황 보기'));
    await tester.pumpAndSettle();
    expect(find.text('movements:OB'), findsOneWidget);
    expect(tracker.actions, ['home_card_tap:stove_league']);
  });

  testWidgets('without a favorite team the card shows league news', (
    tester,
  ) async {
    await pump(tester, movements: sampleMovements());

    expect(find.text('최근 소식'), findsOneWidget);
    expect(find.text('KT → 두산'), findsOneWidget);
    expect(find.text('두산 소속선수 추가 등록'), findsOneWidget);
    expect(find.text('NC로 이적'), findsNothing);
    expect(find.text('NC → 두산'), findsNothing);
    expect(find.text('LG FA 자격취득'), findsNothing);
  });

  testWidgets('without a favorite team and no move in 7 days the card hides', (
    tester,
  ) async {
    await pump(
      tester,
      movements: PlayerMovementsModel.fromJson({
        'seasonYear': 2027,
        'lastScrapedAt': null,
        'movements': [movementJson('old', date: '2026-11-21')],
      }),
    );

    expect(find.text('전력 보강 현황'), findsNothing);
  });
}
