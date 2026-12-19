import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/favorite_team/domain/repositories/favorite_team_repository.dart';
import 'package:jikgwan/features/favorite_team/presentation/providers/favorite_team_providers.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/data/models/standing_model.dart';
import 'package:jikgwan/features/standing/presentation/providers/standing_providers.dart';
import 'package:jikgwan/features/team/data/datasources/team_remote_data_source.dart';
import 'package:jikgwan/features/team/data/models/team_detail_model.dart';
import 'package:jikgwan/features/team/data/models/team_summary_model.dart';
import 'package:jikgwan/features/team/presentation/providers/team_providers.dart';
import 'package:jikgwan/features/team/presentation/screens/team_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/team_fixtures.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

class _FakeTeams implements TeamRemoteDataSource {
  @override
  Future<List<TeamSummaryModel>> getTeams() async => const [];

  @override
  Future<TeamDetailModel> getTeamDetail(String code) async => TeamDetailModel(
    summary: TeamSummaryModel.fromJson(
      teamSummaryJson(
        teamCode: 'LG',
        teamName: 'LG 트윈스',
        recentForm: const ['L', 'W', 'D', 'W', 'W'],
      ),
    ),
    roster: const [],
  );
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
      gamesPlayed: 10,
      wins: 7,
      losses: 3,
      draws: 0,
      winRate: '0.700',
      gamesBehind: '0.0',
      streak: '2승',
      last10: '7승0무3패',
      homeRecord: null,
      awayRecord: null,
    ),
  ];
}

class _FailingSave implements FavoriteTeamRepository {
  @override
  Future<Result<String?>> getFavoriteTeamCode() async => const Ok(null);

  @override
  Future<Result<void>> setFavoriteTeamCode(String? teamCode) async =>
      const Err(CacheFailure());

  @override
  Future<Result<bool>> isPromptDismissed() async => const Ok(false);

  @override
  Future<Result<void>> dismissPrompt() async => const Ok(null);
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  FavoriteTeamRepository? repository,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPreferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
        teamRemoteDataSourceProvider.overrideWithValue(_FakeTeams()),
        standingRemoteDataSourceProvider.overrideWithValue(
          const _FakeStandings(),
        ),
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        if (repository != null)
          favoriteTeamRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(home: TeamDetailScreen(teamCode: 'LG')),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(TeamDetailScreen)),
  );
}

void main() {
  testWidgets('shows recent results as 승, 패, 무', (tester) async {
    await _pump(tester);

    expect(find.text('승'), findsNWidgets(3));
    expect(find.text('패'), findsOneWidget);
    expect(find.text('무'), findsOneWidget);
    expect(find.text('W'), findsNothing);
  });

  testWidgets('hero shows the season and the ongoing streak from standings', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('2026 정규시즌'), findsOneWidget);
    expect(find.text('2승 중'), findsOneWidget);
  });

  testWidgets('star sets this team as the MY team and can be undone', (
    tester,
  ) async {
    final container = await _pump(tester);
    expect(find.text('MY팀으로 정하기'), findsOneWidget);

    await tester.tap(find.text('MY팀으로 정하기'));
    await tester.pumpAndSettle();

    expect(container.read(favoriteTeamCodeProvider).value, 'LG');
    // 기기에 저장돼 앱을 다시 켜도 남는다.
    final saved = await SharedPreferences.getInstance();
    expect(saved.getString('favorite_team_code'), 'LG');
    expect(find.text('MY팀'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('MY팀을 LG로 정했어요'), findsOneWidget);

    await tester.tap(find.text('되돌리기'));
    await tester.pumpAndSettle();

    expect(container.read(favoriteTeamCodeProvider).value, isNull);
    expect(find.text('MY팀으로 정하기'), findsOneWidget);
  });

  testWidgets('star replaces another MY team and names both teams', (
    tester,
  ) async {
    final container = await _pump(tester, prefs: {'favorite_team_code': 'OB'});
    expect(container.read(favoriteTeamCodeProvider).value, 'OB');

    await tester.tap(find.text('MY팀으로 정하기'));
    await tester.pumpAndSettle();

    expect(container.read(favoriteTeamCodeProvider).value, 'LG');
    expect(find.text('MY팀을 두산에서 LG로 바꿨어요'), findsOneWidget);

    await tester.tap(find.text('되돌리기'));
    await tester.pumpAndSettle();
    expect(container.read(favoriteTeamCodeProvider).value, 'OB');
  });

  testWidgets('star on the MY team clears it', (tester) async {
    final container = await _pump(tester, prefs: {'favorite_team_code': 'LG'});

    await tester.tap(find.text('MY팀'));
    await tester.pumpAndSettle();

    expect(container.read(favoriteTeamCodeProvider).value, isNull);
    expect(find.text('MY팀을 해제했어요'), findsOneWidget);
  });

  testWidgets('tells the user when the MY team could not be saved', (
    tester,
  ) async {
    await _pump(tester, repository: _FailingSave());

    await tester.tap(find.text('MY팀으로 정하기'));
    await tester.pumpAndSettle();

    expect(find.text('MY팀을 저장하지 못했어요'), findsOneWidget);
    expect(find.text('MY팀을 LG로 정했어요'), findsNothing);
    expect(find.text('되돌리기'), findsNothing);
  });
}
