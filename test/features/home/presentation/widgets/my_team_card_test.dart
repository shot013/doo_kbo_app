import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/core/widgets/recent_form_badge.dart';
import 'package:jikgwan/features/home/presentation/widgets/my_team_card.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/data/models/standing_model.dart';
import 'package:jikgwan/features/standing/presentation/providers/standing_providers.dart';
import 'package:jikgwan/features/team/data/datasources/team_remote_data_source.dart';
import 'package:jikgwan/features/team/presentation/providers/team_providers.dart';
import 'package:jikgwan/features/team/presentation/screens/team_detail_screen.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import 'package:jikgwan/features/usage_metrics/presentation/usage_tracker.dart';

import '../../../attendance/attendance_test_helpers.dart';

class _Standings implements StandingRemoteDataSource {
  _Standings({this.standings = const [], this.fail = false});

  final List<StandingModel> standings;
  final bool fail;

  /// 정해 두면 응답을 이것이 끝날 때까지 미룬다.
  Completer<void>? hold;

  @override
  Future<List<StandingModel>> getStandings({int? seasonYear}) async {
    await hold?.future;
    if (fail) throw const NotFoundException();
    return standings;
  }
}

class _RecordingTracker extends UsageTracker {
  _RecordingTracker() : super.disabled();

  final actions = <String>[];

  @override
  void action(String name, [Map<String, Object?>? params]) =>
      actions.add('$name:${params?['card']}');
}

StandingModel _standing(
  String code,
  String name, {
  int rank = 2,
  String? gamesBehind = '1.5',
  String? streak = '2승',
}) => StandingModel(
  seasonYear: 2026,
  teamCode: code,
  teamName: name,
  rank: rank,
  gamesPlayed: 20,
  wins: 12,
  losses: 8,
  draws: 0,
  winRate: '0.600',
  gamesBehind: gamesBehind,
  streak: streak,
  last10: null,
  homeRecord: null,
  awayRecord: null,
);

final _routes = [
  GoRoute(
    path: '/',
    builder: (context, state) => const Scaffold(
      body: Column(children: [SeasonHeroHeader(), MyTeamPickCard()]),
    ),
  ),
  GoRoute(
    path: TeamDetailScreen.routePath,
    name: TeamDetailScreen.routeName,
    builder: (context, state) => Text('team:${state.pathParameters['code']}'),
  ),
];

late _RecordingTracker _tracker;

Future<AttendanceHarness> _pump(
  WidgetTester tester, {
  required _Standings standings,
  Map<String, Object> prefs = const {},
}) async {
  _tracker = _RecordingTracker();
  final harness = AttendanceHarness(initialPrefs: prefs);
  await harness.pump(
    tester,
    routes: _routes,
    overrides: [
      standingRemoteDataSourceProvider.overrideWithValue(standings),
      teamRemoteDataSourceProvider.overrideWithValue(
        const TeamDummyDataSource(),
      ),
      usageTrackerProvider.overrideWithValue(_tracker),
    ],
  );
  // 더미 팀 목록은 300ms 뒤에 온다.
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  return harness;
}

void main() {
  group('top panel with a MY team', () {
    testWidgets('shows rank, games behind, streak, and the last five games', (
      tester,
    ) async {
      await _pump(
        tester,
        standings: _Standings(
          standings: [
            _standing('HH', '한화 이글스', rank: 1, gamesBehind: '0'),
            _standing('LG', 'LG 트윈스'),
          ],
        ),
        prefs: {'favorite_team_code': 'LG'},
      );

      expect(find.text('LG 트윈스 2위', findRichText: true), findsOneWidget);
      expect(find.text('1.5경기 차 · 2연승'), findsOneWidget);
      // 더미 LG 최근 5경기: 패 승 승 패 승 (오래된 경기부터).
      final badges = tester
          .widgetList<RecentFormBadge>(find.byType(RecentFormBadge))
          .map((badge) => badge.result);
      expect(badges, ['L', 'W', 'W', 'L', 'W']);

      await tester.tap(find.text('LG 트윈스 2위', findRichText: true));
      await tester.pumpAndSettle();
      expect(find.text('team:LG'), findsOneWidget);
      expect(_tracker.actions, ['home_card_tap:my_team']);
    });

    testWidgets('the leader leaves out games behind', (tester) async {
      await _pump(
        tester,
        standings: _Standings(
          standings: [
            _standing('LG', 'LG 트윈스', rank: 1, gamesBehind: '0', streak: '4승'),
          ],
        ),
        prefs: {'favorite_team_code': 'LG'},
      );

      expect(find.text('LG 트윈스 1위', findRichText: true), findsOneWidget);
      expect(find.text('4연승'), findsOneWidget);
      expect(find.textContaining('경기 차'), findsNothing);
    });

    testWidgets('failed standings keep the team name without a rank', (
      tester,
    ) async {
      await _pump(
        tester,
        standings: _Standings(fail: true),
        prefs: {'favorite_team_code': 'LG'},
      );

      expect(find.text('LG 트윈스', findRichText: true), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'\d위'), findRichText: true),
        findsNothing,
      );

      await tester.tap(find.text('LG 트윈스', findRichText: true));
      await tester.pumpAndSettle();
      expect(find.text('team:LG'), findsNothing);
    });

    testWidgets('large text uses the short team name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(
        tester,
        standings: _Standings(standings: [_standing('LG', 'LG 트윈스')]),
        prefs: {'favorite_team_code': 'LG'},
      );

      expect(find.text('LG 2위', findRichText: true), findsOneWidget);
    });
  });

  group('without a MY team', () {
    testWidgets('the top panel counts today games', (tester) async {
      await _pump(tester, standings: _Standings());

      expect(find.text('오늘 경기 0'), findsOneWidget);
      expect(find.text(MyTeamPickCard.title), findsOneWidget);
    });

    testWidgets('tapping a team in the card makes it the MY team', (
      tester,
    ) async {
      final harness = await _pump(tester, standings: _Standings());

      await tester.tap(find.text('두산'));
      await tester.pumpAndSettle();

      expect(harness.prefs.getString('favorite_team_code'), 'OB');
      expect(_tracker.actions.first, 'home_card_tap:pick_team');
    });

    testWidgets('the card lists the ten teams in the sheet order', (
      tester,
    ) async {
      await _pump(tester, standings: _Standings());

      final names = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(MyTeamPickCard),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data)
          .skip(2)
          .toList();
      expect(names, [
        'LG',
        '두산',
        'KIA',
        '삼성',
        '롯데',
        '한화',
        'SSG',
        'NC',
        'KT',
        '키움',
      ]);
    });

    testWidgets('closing the card saves the choice', (tester) async {
      final harness = await _pump(tester, standings: _Standings());

      await tester.tap(find.byTooltip('닫기'));
      await tester.pumpAndSettle();

      expect(harness.prefs.getBool('favorite_team_prompt_dismissed'), isTrue);
    });
  });
}
