import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/features/attendance/data/models/attendance_record_model.dart';
import 'package:jikgwan/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:jikgwan/features/attendance/domain/entities/attendance_record.dart';
import 'package:jikgwan/features/attendance/presentation/screens/add_attendance_screen.dart';
import 'package:jikgwan/features/attendance/presentation/screens/my_attendance_screen.dart';
import 'package:jikgwan/features/game/data/models/game_model.dart';
import 'package:jikgwan/features/game/domain/entities/game_status.dart';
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

/// 개막 일정과 MY팀 개막 일정을 정해 둘 수 있는 경기 데이터 소스.
class _Games extends FakeGameDataSource {
  _Games({
    super.results,
    this.opening = const [],
    this.teamGames = const {},
    this.teamGamesPending,
    this.teamGamesFail = false,
    this.openingPending,
  });

  final List<GameModel> opening;
  final Map<String, List<GameModel>> teamGames;

  /// 있으면 MY팀 개막 일정이 이것이 끝날 때까지 오지 않는다.
  final Completer<void>? teamGamesPending;
  final bool teamGamesFail;

  /// 있으면 개막 일정이 이것이 끝날 때까지 오지 않는다.
  final Completer<void>? openingPending;
  final teamRequests = <String>[];

  @override
  Future<List<GameModel>> getSeasonOpeningGames(int seasonYear) async {
    await openingPending?.future;
    return opening;
  }

  @override
  Future<List<GameModel>> getTeamSeasonOpeningGames({
    required String teamCode,
    required int seasonYear,
    required int limit,
  }) async {
    teamRequests.add('$teamCode:$seasonYear:$limit');
    await teamGamesPending?.future;
    if (teamGamesFail) throw const ServerException();
    return teamGames[teamCode] ?? const [];
  }
}

const _teamNames = {
  'LG': 'LG 트윈스',
  'OB': '두산 베어스',
  'SK': 'SSG 랜더스',
  'HT': 'KIA 타이거즈',
  'SS': '삼성 라이온즈',
  'WO': '키움 히어로즈',
  'LT': '롯데 자이언츠',
  'HH': '한화 이글스',
  'NC': 'NC 다이노스',
  'KT': 'KT 위즈',
};

/// 2027 정규시즌 예정 경기. [hour]·[minute]은 한국 시간, null이면 시각 없음(00:00).
GameModel _scheduled(
  String date,
  String home,
  String away, {
  int? hour = 14,
  int minute = 0,
  String? stadium,
}) {
  final day = DateTime.parse(date);
  return GameModel(
    id: '${date.replaceAll('-', '')}$away${home}0',
    seasonYear: 2027,
    gameDate: date,
    scheduledAt: DateTime.utc(
      day.year,
      day.month,
      day.day,
      hour ?? 0,
      minute,
    ).subtract(const Duration(hours: 9)),
    stadium: stadium,
    homeTeamCode: home,
    homeTeamName: _teamNames[home]!,
    awayTeamCode: away,
    awayTeamName: _teamNames[away]!,
    homeScore: null,
    awayScore: null,
    homeStarterPitcher: null,
    awayStarterPitcher: null,
    currentInning: null,
    status: GameStatus.scheduled,
  );
}

/// 2027-03-20 (토) 개막전 5경기 (예상도 02).
final _openingDay = [
  _scheduled('2027-03-20', 'LG', 'OB', stadium: '잠실'),
  _scheduled('2027-03-20', 'SK', 'HT', stadium: '문학'),
  _scheduled('2027-03-20', 'SS', 'WO', stadium: '대구'),
  _scheduled('2027-03-20', 'LT', 'HH', stadium: '사직'),
  _scheduled('2027-03-20', 'NC', 'KT', stadium: '창원'),
];

/// LG의 첫 5경기 (예상도 01 ②).
final _lgGames = [
  _scheduled('2027-03-20', 'LG', 'OB', stadium: '잠실'),
  _scheduled('2027-03-21', 'LG', 'OB', stadium: '잠실'),
  _scheduled('2027-03-23', 'KT', 'LG', hour: 18, minute: 30, stadium: '수원'),
  _scheduled('2027-03-24', 'KT', 'LG', hour: 18, minute: 30, stadium: '수원'),
  _scheduled('2027-03-25', 'KT', 'LG', hour: 18, minute: 30, stadium: '수원'),
];

/// 2027-01-01 (금) 12:00. 개막(03-20)까지 D-78.
final _newYear = DateTime(2027, 1, 1, 12);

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
    DateTime? now,
  }) async {
    tracker = _RecordingTracker();
    records = _FakeRecords(empty: emptyRecords);
    final harness = AttendanceHarness(
      games: games ?? _offseasonGames,
      initialPrefs: prefs,
      now: now,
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
    expect(find.text('2026 한국시리즈 우승'), findsOneWidget);
    expect(find.text('LG 트윈스'), findsOneWidget);
    expect(find.text('응원하는 팀을 골라 주세요'), findsOneWidget);
    expect(find.text('2026 최종 순위'), findsOneWidget);
    expect(find.text('74승 67패 3무'), findsNothing);
    expect(find.text('올해 다녀온 경기가 있나요?'), findsOneWidget);
    expect(find.text('2026 시즌 1위'), findsOneWidget);
    expect(find.text('.342'), findsOneWidget);
    expect(find.text('김타율'), findsWidgets);
    expect(records.requestedLimits, [100]);

    await tester.tap(find.text('기록하기'));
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

    expect(find.text('두산 베어스 2026 시즌'), findsOneWidget);
    expect(find.text('4위'), findsOneWidget);
    expect(find.text('74승 67패 3무'), findsOneWidget);
    expect(find.textContaining('승률 .525 · 팀 타율'), findsOneWidget);
    expect(find.text('나의 직관 2026'), findsOneWidget);
    expect(find.text('1경기 · 0승 1패 · 승률 .000'), findsOneWidget);
    expect(find.textContaining('마지막 09.27 (일)'), findsOneWidget);
    expect(find.text('응원하는 팀을 골라 주세요'), findsNothing);

    await tester.tap(find.text('4위'));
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

    await tester.tap(find.text('기록 전체'));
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

    expect(find.text('2027 개막까지 D-119', findRichText: true), findsOneWidget);
    expect(find.text('전력 보강 현황'), findsOneWidget);
    expect(
      find.textContaining('영입 2 · 잔류 1 · 이탈 2', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('KT에서 이적'), findsOneWidget);
    expect(find.text('소속선수 추가 등록'), findsOneWidget);
    expect(find.text('치료·재활명단'), findsOneWidget);
    expect(find.text('1명 · 양자격'), findsOneWidget);

    await tester.tap(find.text('전체 구단'));
    await tester.pumpAndSettle();
    expect(find.text('movements:OB'), findsOneWidget);
    expect(tracker.actions, ['home_card_tap:stove_league']);
  });

  testWidgets('without a favorite team the card shows league news', (
    tester,
  ) async {
    await pump(tester, movements: sampleMovements());

    expect(find.text('전체 구단'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'영입 \d'), findRichText: true),
      findsNothing,
    );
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

  group('opening prep from January 1 (KAN-174)', () {
    _Games prepGames({
      List<GameModel>? opening,
      Map<String, List<GameModel>>? teamGames,
      Completer<void>? pending,
      bool fail = false,
    }) => _Games(
      results: _ksFinal,
      opening: opening ?? _openingDay,
      teamGames: teamGames ?? {'LG': _lgGames},
      teamGamesPending: pending,
      teamGamesFail: fail,
    );

    testWidgets('December 31 keeps the band and the stove league card', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(),
        prefs: {'favorite_team_code': 'LG'},
        movements: sampleMovements(),
        now: DateTime(2026, 12, 31, 12),
      );

      expect(find.text('2027 개막까지 D-79', findRichText: true), findsOneWidget);
      expect(find.text('전체 구단'), findsOneWidget);
      expect(find.text('LG 개막 일정'), findsNothing);
      expect(find.text('FA·트레이드·방출 소식'), findsNothing);
    });

    testWidgets('favorite team sees the countdown, its first 5 games and the '
        'stove league line', (tester) async {
      final games = prepGames();
      await pump(
        tester,
        games: games,
        prefs: {'favorite_team_code': 'LG'},
        movements: sampleMovements(),
        now: _newYear,
      );

      expect(games.teamRequests, ['LG:2027:5']);
      expect(find.text('01.01 (금) · 2027 시즌 개막까지'), findsOneWidget);
      expect(find.text('D-78'), findsOneWidget);
      expect(find.text('03.20 (토) 14:00'), findsOneWidget);
      expect(find.text('개막전 · 잠실 두산전'), findsOneWidget);
      expect(find.text('03.20 (토)'), findsOneWidget);

      expect(find.text('LG 개막 일정'), findsOneWidget);
      expect(find.text('첫 5경기'), findsOneWidget);
      expect(find.text('두산전'), findsNWidgets(2));
      expect(find.text('KT전'), findsNWidgets(3));
      expect(find.text('홈 · 잠실'), findsNWidgets(2));
      expect(find.text('원정 · 수원'), findsNWidgets(3));
      expect(find.text('14:00'), findsNWidgets(2));
      expect(find.text('18:30'), findsNWidgets(3));
      expect(find.text('개막전'), findsOneWidget);

      // 전력 보강 현황 묶음 대신 맨 아래 한 줄.
      expect(find.text('전체 구단'), findsNothing);
      expect(find.textContaining('영입 2', findRichText: true), findsNothing);
      expect(find.text('전력 보강 현황'), findsOneWidget);
      expect(find.text('FA·트레이드·방출 소식'), findsOneWidget);
      expect(find.text('LG 2026 결산'), findsOneWidget);
      expect(find.text('1위 · 0승 0패 0무'), findsNothing);
      expect(find.text('나의 직관 2026'), findsOneWidget);
      expect(find.text('2026 시즌 1위'), findsOneWidget);

      await tester.tap(find.text('FA·트레이드·방출 소식'));
      await tester.pumpAndSettle();
      expect(find.text('movements:LG'), findsOneWidget);
      expect(tracker.actions, ['home_card_tap:stove_league']);
    });

    testWidgets('the expand row shows the other opening games in place', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(),
        prefs: {'favorite_team_code': 'LG'},
        now: _newYear,
      );

      expect(find.text('SSG'), findsNothing);
      await tester.tap(find.text('개막전 다른 경기 4개'));
      await tester.pumpAndSettle();

      expect(find.text('03.20 (토) 개막전 다른 경기'), findsOneWidget);
      expect(find.text('SSG'), findsOneWidget);
      expect(find.text('KIA'), findsOneWidget);
      expect(find.text('문학'), findsOneWidget);
      expect(find.text('창원'), findsOneWidget);
      expect(find.text('개막전 다른 경기 접기'), findsOneWidget);

      await tester.tap(find.text('개막전 다른 경기 접기'));
      await tester.pumpAndSettle();
      expect(find.text('SSG'), findsNothing);
      // 펼칠 때만 센다.
      expect(tracker.actions, ['home_card_tap:opening_schedule']);
    });

    testWidgets('without a favorite team the card shows all opening games', (
      tester,
    ) async {
      final games = prepGames();
      await pump(tester, games: games, now: _newYear);

      expect(games.teamRequests, isEmpty);
      expect(find.text('개막전 5경기'), findsOneWidget);
      expect(find.text('2027 개막전'), findsOneWidget);
      expect(find.text('03.20 (토) · 5경기'), findsOneWidget);
      expect(find.text('LG'), findsWidgets);
      expect(find.text('잠실'), findsOneWidget);
      expect(find.text('14:00'), findsNWidgets(5));
      expect(find.textContaining('개막전 다른 경기'), findsNothing);
      expect(find.text('응원하는 팀을 골라 주세요'), findsOneWidget);
      expect(find.text('2026 최종 순위'), findsOneWidget);
      expect(find.text('FA·트레이드·방출 소식'), findsOneWidget);
    });

    testWidgets('no favorite team games falls back to the opening games', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(teamGames: const {}),
        prefs: {'favorite_team_code': 'LG'},
        now: _newYear,
      );

      expect(find.text('LG 개막 일정'), findsNothing);
      expect(find.text('2027 개막전'), findsOneWidget);
    });

    testWidgets('a failed favorite team schedule falls back quietly', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(fail: true),
        prefs: {'favorite_team_code': 'LG'},
        now: _newYear,
      );
      // 서버 오류는 두 번까지 짧게 다시 한다 (retryServerErrorsOnly).
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('D-78'), findsOneWidget);
      expect(find.text('2027 개막전'), findsOneWidget);
    });

    testWidgets('holds the card place while the team schedule loads', (
      tester,
    ) async {
      final pending = Completer<void>();
      await pump(
        tester,
        games: prepGames(pending: pending),
        prefs: {'favorite_team_code': 'LG'},
        now: _newYear,
      );

      expect(find.text('D-78'), findsOneWidget);
      expect(find.text('LG 개막 일정'), findsOneWidget);
      expect(find.text('두산전'), findsNothing);

      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('두산전'), findsNWidgets(2));
    });

    testWidgets('holds both places without the stove card while the '
        'opening schedule loads', (tester) async {
      final pending = Completer<void>();
      await pump(
        tester,
        games: _Games(
          results: _ksFinal,
          opening: _openingDay,
          openingPending: pending,
        ),
        prefs: {'favorite_team_code': 'OB'},
        movements: sampleMovements(),
        now: _newYear,
      );

      expect(find.text('나의 직관 2026'), findsOneWidget);
      expect(find.textContaining('개막까지'), findsNothing);
      expect(find.text('전력 보강 현황'), findsNothing);
      expect(find.text('전체 구단'), findsNothing);

      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('D-78'), findsOneWidget);
      expect(find.text('2027 개막전'), findsOneWidget);
    });

    testWidgets('few games, no time and no stadium show what exists', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(
          teamGames: {
            'LG': [
              _scheduled('2027-03-20', 'LG', 'OB', hour: null),
              _scheduled('2027-03-21', 'LG', 'OB', hour: null),
              _scheduled('2027-03-23', 'KT', 'LG', hour: null),
            ],
          },
        ),
        prefs: {'favorite_team_code': 'LG'},
        now: _newYear,
      );

      expect(find.text('첫 3경기'), findsOneWidget);
      expect(find.text('홈'), findsNWidgets(2));
      expect(find.text('원정'), findsOneWidget);
      expect(find.text('00:00'), findsNothing);
      expect(find.text('미정'), findsNothing);
    });

    testWidgets('only the favorite team plays opening day: no expand row', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(opening: [_openingDay.first]),
        prefs: {'favorite_team_code': 'LG'},
        now: _newYear,
      );

      expect(find.text('LG 개막 일정'), findsOneWidget);
      expect(find.textContaining('개막전 다른 경기'), findsNothing);
    });

    testWidgets('opening day shows D-DAY', (tester) async {
      await pump(
        tester,
        games: prepGames(),
        prefs: {'favorite_team_code': 'LG'},
        now: DateTime(2027, 3, 20, 9),
      );

      expect(find.text('03.20 (토) · 2027 시즌 개막'), findsOneWidget);
      expect(find.text('D-DAY'), findsOneWidget);
    });

    testWidgets('no next season schedule keeps the current offseason home', (
      tester,
    ) async {
      await pump(
        tester,
        games: prepGames(opening: const []),
        prefs: {'favorite_team_code': 'OB'},
        movements: sampleMovements(),
        now: _newYear,
      );

      expect(find.textContaining('개막까지'), findsNothing);
      expect(find.text('전체 구단'), findsOneWidget);
      expect(find.text('FA·트레이드·방출 소식'), findsNothing);
    });

    testWidgets('after opening day the countdown hides', (tester) async {
      await pump(
        tester,
        games: prepGames(),
        prefs: {'favorite_team_code': 'OB'},
        movements: sampleMovements(),
        now: DateTime(2027, 3, 21, 12),
      );

      expect(find.textContaining('개막'), findsNothing);
      expect(find.text('전체 구단'), findsOneWidget);
    });
  });
}
