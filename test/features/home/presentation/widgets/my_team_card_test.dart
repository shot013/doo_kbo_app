import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/core/widgets/recent_form_badge.dart';
import 'package:jikgwan/features/favorite_team/presentation/providers/favorite_team_providers.dart';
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
    builder: (context, state) => const Scaffold(body: MyTeamSlot()),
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
  group('with a MY team', () {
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

      expect(find.text('LG 트윈스'), findsOneWidget);
      expect(find.text('게임차 1.5 · 2연승', findRichText: true), findsOneWidget);
      expect(find.text('2위'), findsOneWidget);
      expect(find.text('최근 5경기'), findsOneWidget);
      // 더미 LG 최근 5경기: 패 승 승 패 승 (오래된 경기부터).
      final badges = tester
          .widgetList<RecentFormBadge>(find.byType(RecentFormBadge))
          .map((badge) => badge.result);
      expect(badges, ['L', 'W', 'W', 'L', 'W']);
      expect(find.text('응원하는 팀이 있나요?'), findsNothing);

      await tester.tap(find.text('LG 트윈스'));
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

      expect(find.text('4연승', findRichText: true), findsOneWidget);
      expect(find.textContaining('게임차', findRichText: true), findsNothing);
      expect(find.text('1위'), findsOneWidget);
    });

    testWidgets('holds the place with an empty card while loading', (
      tester,
    ) async {
      final standings = _Standings(standings: [_standing('LG', 'LG 트윈스')])
        ..hold = Completer<void>();
      await _pump(
        tester,
        standings: standings,
        prefs: {'favorite_team_code': 'LG'},
      );

      final placeholder = find.byKey(const ValueKey('myTeamCardPlaceholder'));
      expect(placeholder, findsOneWidget);
      expect(tester.getSize(placeholder).height, MyTeamSlot.placeholderHeight);

      standings.hold!.complete();
      await tester.pumpAndSettle();
      expect(placeholder, findsNothing);
      expect(find.text('2위'), findsOneWidget);
    });

    testWidgets('hides the card when standings fail or miss the team', (
      tester,
    ) async {
      await _pump(
        tester,
        standings: _Standings(fail: true),
        prefs: {'favorite_team_code': 'LG'},
      );
      expect(find.byType(MyTeamCard), findsNothing);
      expect(find.byType(MyTeamPromptCard), findsNothing);
    });

    testWidgets('hides the card when the team is not in the standings', (
      tester,
    ) async {
      await _pump(
        tester,
        standings: _Standings(standings: [_standing('HH', '한화 이글스')]),
        prefs: {'favorite_team_code': 'LG'},
      );
      expect(find.byType(MyTeamCard), findsNothing);
    });
  });

  group('without a MY team', () {
    testWidgets('shows the prompt card, which opens the team picker', (
      tester,
    ) async {
      await _pump(tester, standings: _Standings());

      expect(find.text('응원하는 팀이 있나요?'), findsOneWidget);
      expect(find.byType(MyTeamCard), findsNothing);

      await tester.tap(find.text('MY팀 고르기'));
      await tester.pumpAndSettle();
      expect(_tracker.actions, ['home_card_tap:pick_team']);
      // 고르기 시트 제목도 같은 말이다.
      expect(find.text('MY팀 고르기'), findsNWidgets(2));
    });

    testWidgets('closing the prompt hides it for good', (tester) async {
      final harness = await _pump(tester, standings: _Standings());

      await tester.tap(find.byTooltip('닫기'));
      await tester.pumpAndSettle();

      expect(find.text('응원하는 팀이 있나요?'), findsNothing);
      expect(harness.prefs.getBool('favorite_team_prompt_dismissed'), isTrue);
    });

    testWidgets('a dismissed prompt stays hidden', (tester) async {
      await _pump(
        tester,
        standings: _Standings(),
        prefs: {'favorite_team_prompt_dismissed': true},
      );
      expect(find.byType(MyTeamPromptCard), findsNothing);
    });

    testWidgets('picking a team swaps the prompt for the MY team card', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        standings: _Standings(standings: [_standing('LG', 'LG 트윈스')]),
      );

      await harness.container
          .read(favoriteTeamCodeProvider.notifier)
          .select('LG');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.byType(MyTeamPromptCard), findsNothing);
      expect(find.text('LG 트윈스'), findsOneWidget);
    });
  });
}
