import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/features/attendance/domain/entities/attendance_source.dart';
import 'package:jikgwan/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jikgwan/features/attendance/presentation/screens/my_attendance_screen.dart';
import 'package:jikgwan/features/game/data/models/game_model.dart';
import 'package:jikgwan/features/game/domain/entities/game_status.dart';
import 'package:jikgwan/features/game/presentation/screens/game_preview_screen.dart';
import 'package:jikgwan/features/game_summary/presentation/screens/game_summary_screen.dart';
import 'package:jikgwan/features/home/presentation/widgets/my_team_card.dart';
import 'package:jikgwan/features/home/presentation/widgets/today_game_section.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/presentation/providers/standing_providers.dart';
import 'package:jikgwan/features/team/data/datasources/team_remote_data_source.dart';
import 'package:jikgwan/features/team/presentation/providers/team_providers.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import 'package:jikgwan/features/usage_metrics/presentation/usage_tracker.dart';

import '../../../attendance/attendance_test_helpers.dart';

/// 테스트의 오늘 (attendance_test_helpers의 testNow).
const _today = '2026-11-28';

/// 다음 경기 요청을 정해 두는 데이터 소스.
class _HomeGames extends FakeGameDataSource {
  _HomeGames({
    required List<GameModel> today,
    this.scheduled = const [],
    this.failNext = false,
  }) : super(gamesByDate: {_today: today});

  final List<GameModel> scheduled;
  final bool failNext;

  @override
  Future<List<GameModel>> getScheduledTeamGames(String teamCode) async {
    if (failNext) throw const ServerException();
    return scheduled;
  }
}

class _RecordingTracker extends UsageTracker {
  _RecordingTracker() : super.disabled();

  final actions = <String>[];

  @override
  void action(String name, [Map<String, Object?>? params]) =>
      actions.add('$name:${params?['card'] ?? params?['source']}');
}

/// 오늘 경기. 시작 시각은 testNow 기준으로 정한다.
GameModel _game(
  String id, {
  required String home,
  required String away,
  GameStatus status = GameStatus.scheduled,
  int? homeScore,
  int? awayScore,
  String? inning,
  bool started = false,
  DateTime? updatedAt,
  String date = _today,
}) => GameModel(
  id: id,
  seasonYear: 2026,
  gameDate: date,
  scheduledAt: started
      ? testNow.subtract(const Duration(hours: 1))
      : testNow.add(const Duration(hours: 6)),
  stadium: '잠실',
  homeTeamCode: home,
  homeTeamName: _names[home]!,
  awayTeamCode: away,
  awayTeamName: _names[away]!,
  homeScore: homeScore,
  awayScore: awayScore,
  homeStarterPitcher: null,
  awayStarterPitcher: null,
  currentInning: inning,
  status: status,
  updatedAt: updatedAt,
);

const _names = {
  'LG': 'LG 트윈스',
  'OB': '두산 베어스',
  'HH': '한화 이글스',
  'KT': 'kt wiz',
  'SS': 'SSG 랜더스',
  'NC': 'NC 다이노스',
};

/// 20:00 KST
final _collectedAt = DateTime.utc(2026, 11, 28, 11);

final _lgGame = _game('lg', home: 'OB', away: 'LG');
final _hhGame = _game('hh', home: 'HH', away: 'KT');

final _nextGame = GameModel(
  id: 'next',
  seasonYear: 2026,
  gameDate: '2026-12-01',
  scheduledAt: DateTime.utc(2026, 12, 1, 9, 30),
  stadium: '문학',
  homeTeamCode: 'SS',
  homeTeamName: 'SSG 랜더스',
  awayTeamCode: 'LG',
  awayTeamName: 'LG 트윈스',
  homeScore: null,
  awayScore: null,
  homeStarterPitcher: null,
  awayStarterPitcher: null,
  currentInning: null,
  status: GameStatus.scheduled,
);

final _routes = [
  GoRoute(
    path: '/',
    builder: (context, state) => const Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [SeasonHomeTop(), OtherGamesSection()]),
      ),
    ),
  ),
  GoRoute(
    path: GameSummaryScreen.routePath,
    name: GameSummaryScreen.routeName,
    builder: (context, state) => Text(
      'summary:${state.uri.queryParameters['date']}:'
      '${state.uri.queryParameters['gameId']}',
    ),
  ),
  GoRoute(
    path: GamePreviewScreen.routePath,
    name: GamePreviewScreen.routeName,
    builder: (context, state) => Text('preview:${state.pathParameters['id']}'),
  ),
  GoRoute(
    path: MyAttendanceScreen.routePath,
    name: MyAttendanceScreen.routeName,
    builder: (context, state) => const Text('my attendance'),
  ),
];

late _RecordingTracker _tracker;

/// 오늘 경기 목록 안에서만 찾는다 (팀 고르기 칸에도 팀 이름이 있다).
Finder _inList(Finder finder) =>
    find.descendant(of: find.byType(OtherGamesSection), matching: finder);

/// 더미 자료의 300ms 지연을 넘긴다.
Future<void> _settleData(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

/// 위쪽 면의 순위·최근 5경기는 더미 자료로.
final _dataOverrides = [
  standingRemoteDataSourceProvider.overrideWithValue(
    const StandingDummyDataSource(),
  ),
  teamRemoteDataSourceProvider.overrideWithValue(const TeamDummyDataSource()),
];

Future<AttendanceHarness> _pump(
  WidgetTester tester, {
  required List<GameModel> today,
  String? myTeam,
  List<GameModel> scheduled = const [],
  bool failNext = false,
}) async {
  _tracker = _RecordingTracker();
  final harness = AttendanceHarness(
    games: _HomeGames(today: today, scheduled: scheduled, failNext: failNext),
    initialPrefs: {'favorite_team_code': ?myTeam},
  );
  await harness.pump(
    tester,
    routes: _routes,
    overrides: [
      usageTrackerProvider.overrideWithValue(_tracker),
      ..._dataOverrides,
    ],
  );
  await _settleData(tester);
  return harness;
}

void main() {
  group('without a MY team', () {
    testWidgets('shows the team picker and every game with a small button', (
      tester,
    ) async {
      await _pump(tester, today: [_lgGame, _hhGame]);

      expect(find.text('응원하는 팀을 골라 주세요'), findsOneWidget);
      expect(find.text('오늘 경기 2'), findsOneWidget);
      expect(_inList(find.text('LG')), findsOneWidget);
      expect(_inList(find.text('한화')), findsOneWidget);
      expect(find.byKey(const ValueKey('smallAttendButton')), findsNWidgets(2));
      expect(find.text('오늘 직관해요'), findsNothing);
      expect(find.text('다른 경기'), findsNothing);
    });

    testWidgets('picking a team from the card makes it the MY team', (
      tester,
    ) async {
      final harness = await _pump(tester, today: [_lgGame, _hhGame]);

      await tester.tap(
        find.descendant(
          of: find.byType(MyTeamPickCard),
          matching: find.text('한화'),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      await _settleData(tester);

      expect(harness.prefs.getString('favorite_team_code'), 'HH');
      expect(find.text('응원하는 팀을 골라 주세요'), findsNothing);
      expect(_tracker.actions, contains('home_card_tap:pick_team'));
    });

    testWidgets('closing the card leaves only the top panel', (tester) async {
      await _pump(tester, today: [_lgGame]);

      await tester.tap(find.byTooltip('닫기'));
      await tester.pumpAndSettle();

      expect(find.text('응원하는 팀을 골라 주세요'), findsNothing);
      expect(find.text('오늘 경기 1'), findsOneWidget);
    });

    testWidgets('the empty card only says there is no game', (tester) async {
      await _pump(tester, today: const []);

      expect(find.text('오늘은 경기가 없어요'), findsOneWidget);
      expect(find.textContaining('MY팀 경기'), findsNothing);
      expect(find.text('다음 경기'), findsNothing);
    });

    testWidgets(
      'tapping the small button checks attendance without opening the game',
      (tester) async {
        final harness = await _pump(tester, today: [_lgGame]);

        await tester.tap(find.byKey(const ValueKey('smallAttendButton')));
        await tester.pumpAndSettle();

        expect(find.text('나의 직관에 추가했어요'), findsOneWidget);
        expect(find.textContaining('preview:'), findsNothing);
        expect(
          harness.container.read(attendanceRecordsProvider).contains('lg'),
          isTrue,
        );
        expect(harness.analytics.events, ['check:lg:home']);
        expect(_tracker.actions, ['attendance_check:home']);
      },
    );

    testWidgets(
      'tapping the away team name opens the preview, not attendance (QA)',
      (tester) async {
        final harness = await _pump(tester, today: [_lgGame]);

        // 작은 직관 버튼 바로 아래의 원정 팀 이름.
        await tester.tap(_inList(find.text('LG')));
        await tester.pumpAndSettle();

        expect(find.text('preview:lg'), findsOneWidget);
        expect(
          harness.container.read(attendanceRecordsProvider).isEmpty,
          isTrue,
        );
      },
    );
  });

  group('with a MY team', () {
    testWidgets('shows the MY team card and lists the other games', (
      tester,
    ) async {
      await _pump(tester, today: [_lgGame, _hhGame], myTeam: 'LG');

      expect(find.text('LG'), findsOneWidget);
      expect(find.text('오늘 직관해요'), findsOneWidget);
      expect(find.text('다른 경기'), findsOneWidget);
      expect(find.text('경기 1'), findsOneWidget);
      expect(find.text('한화'), findsOneWidget);
      expect(find.byKey(const ValueKey('smallAttendButton')), findsOneWidget);
      expect(find.textContaining('보기'), findsNothing);
    });

    testWidgets('the large button keeps its words before the game ends', (
      tester,
    ) async {
      final harness = await _pump(tester, today: [_lgGame], myTeam: 'LG');

      await tester.tap(find.text('오늘 직관해요'));
      await tester.pumpAndSettle();

      expect(find.text('오늘 직관해요'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('나의 직관에 추가했어요'), findsOneWidget);
      expect(
        harness.container.read(attendanceRecordsProvider).contains('lg'),
        isTrue,
      );

      await tester.tap(find.text('오늘 직관해요'));
      await tester.pumpAndSettle();
      expect(find.text('나의 직관에서 뺐어요'), findsOneWidget);
      expect(
        harness.container.read(attendanceRecordsProvider).contains('lg'),
        isFalse,
      );
    });

    testWidgets(
      'a finished card shows the summary hint and opens the summary',
      (tester) async {
        await _pump(
          tester,
          today: [
            _game(
              'lg',
              home: 'OB',
              away: 'LG',
              status: GameStatus.finished,
              homeScore: 2,
              awayScore: 3,
              started: true,
              updatedAt: _collectedAt,
            ),
          ],
          myTeam: 'LG',
        );

        expect(find.text('잠실 · 경기 종료'), findsOneWidget);
        expect(find.text('경기 요약'), findsOneWidget);
        expect(find.textContaining('기준'), findsNothing);
        expect(find.text('이 경기 직관했어요'), findsOneWidget);

        await tester.tap(find.text('이 경기 직관했어요'));
        await tester.pumpAndSettle();
        expect(find.text('직관한 경기예요'), findsOneWidget);

        await tester.tap(find.text('LG'));
        await tester.pumpAndSettle();
        expect(find.text('summary:$_today:lg'), findsOneWidget);
        expect(_tracker.actions.last, 'home_card_tap:today_game');
      },
    );

    testWidgets('a live card shows the inning with the collection time', (
      tester,
    ) async {
      await _pump(
        tester,
        today: [
          _game(
            'lg',
            home: 'OB',
            away: 'LG',
            status: GameStatus.inProgress,
            homeScore: 2,
            awayScore: 3,
            inning: '5회말',
            started: true,
            updatedAt: _collectedAt,
          ),
        ],
        myTeam: 'LG',
      );

      expect(find.text('5회말'), findsOneWidget);
      expect(find.text('20:00 기준'), findsOneWidget);

      await tester.tap(find.text('LG'));
      await tester.pumpAndSettle();
      expect(find.text('preview:lg'), findsOneWidget);
    });

    testWidgets('a scheduled game past its start shows the collection time', (
      tester,
    ) async {
      await _pump(
        tester,
        today: [
          _game(
            'lg',
            home: 'OB',
            away: 'LG',
            started: true,
            updatedAt: _collectedAt,
          ),
        ],
        myTeam: 'LG',
      );

      expect(find.textContaining('경기 예정'), findsOneWidget);
      expect(find.text('20:00 기준'), findsOneWidget);
    });

    testWidgets('the empty card shows the next game in its second line', (
      tester,
    ) async {
      await _pump(
        tester,
        today: [_hhGame],
        myTeam: 'LG',
        scheduled: [_nextGame],
      );

      expect(find.text('오늘은 LG 경기가 없어요'), findsOneWidget);
      expect(find.text('다음 경기'), findsOneWidget);
      expect(find.text('12.01 (화) 18:30 · 문학 SSG전'), findsOneWidget);
      // MY팀 경기가 없는 날은 모든 경기가 "오늘 경기"로.
      expect(find.text('오늘 경기'), findsOneWidget);
      expect(find.text('한화'), findsOneWidget);
    });

    testWidgets('without a next game the empty card only has its title', (
      tester,
    ) async {
      await _pump(tester, today: const [], myTeam: 'LG');

      expect(find.text('오늘은 LG 경기가 없어요'), findsOneWidget);
      expect(find.text('다음 경기'), findsNothing);
    });

    testWidgets('a failed next game request looks like no next game', (
      tester,
    ) async {
      await _pump(tester, today: const [], myTeam: 'LG', failNext: true);
      // 서버 오류는 두 번까지 다시 해 본다.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('오늘은 LG 경기가 없어요'), findsOneWidget);
      expect(find.text('다음 경기'), findsNothing);
      expect(find.textContaining('불러오지 못'), findsNothing);
    });

    testWidgets(
      'a cancelled MY team game keeps its card without a button and adds the next game',
      (tester) async {
        await _pump(
          tester,
          today: [
            _game('lg', home: 'OB', away: 'LG', status: GameStatus.cancelled),
            _hhGame,
          ],
          myTeam: 'LG',
          scheduled: [_nextGame],
        );

        expect(find.text('경기 취소'), findsOneWidget);
        expect(find.text('경기가 열리지 않았어요'), findsOneWidget);
        expect(find.text('오늘 직관해요'), findsNothing);
        expect(find.text('12.01 (화) 18:30 · 문학 SSG전'), findsOneWidget);
        expect(find.text('다른 경기'), findsOneWidget);
      },
    );

    testWidgets('a cancelled game already checked keeps its button to undo', (
      tester,
    ) async {
      final harness = AttendanceHarness(
        games: _HomeGames(
          today: [
            _game('lg', home: 'OB', away: 'LG', status: GameStatus.cancelled),
          ],
        ),
        initialPrefs: {'favorite_team_code': 'LG'},
      );
      _tracker = _RecordingTracker();
      await harness.pump(
        tester,
        routes: _routes,
        overrides: [
          usageTrackerProvider.overrideWithValue(_tracker),
          ..._dataOverrides,
        ],
      );
      await _settleData(tester);
      await harness.container
          .read(attendanceRecordsProvider.notifier)
          .check(
            attendanceGame(
              'lg',
              date: _today,
              home: 'OB',
              away: 'LG',
              status: GameStatus.cancelled,
            ),
            AttendanceSource.home,
          );
      await tester.pumpAndSettle();

      expect(find.text('오늘 직관해요'), findsOneWidget);
    });
  });
}
