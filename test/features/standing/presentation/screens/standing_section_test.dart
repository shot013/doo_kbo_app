import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/data/models/standing_model.dart';
import 'package:jikgwan/features/standing/presentation/providers/standing_providers.dart';
import 'package:jikgwan/features/standing/presentation/screens/standing_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

class _FakeStandings implements StandingRemoteDataSource {
  const _FakeStandings({
    this.seasonYear,
    this.fails = false,
    this.streak,
    this.last10,
  });

  /// null이면 빈 순위.
  final int? seasonYear;
  final bool fails;
  final String? streak;
  final String? last10;

  @override
  Future<List<StandingModel>> getStandings({int? seasonYear}) async {
    if (fails) throw const ServerException('순위 정보를 불러오지 못했습니다.');
    final year = this.seasonYear;
    if (year == null) return const [];
    return [
      StandingModel(
        seasonYear: year,
        teamCode: 'LG',
        teamName: 'LG 트윈스',
        rank: 1,
        gamesPlayed: 1,
        wins: 1,
        losses: 0,
        draws: 0,
        winRate: '1.000',
        gamesBehind: '0.0',
        streak: streak,
        last10: last10,
        homeRecord: null,
        awayRecord: null,
      ),
    ];
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakeStandings source, {
  String? favoriteTeamCode,
}) async {
  SharedPreferences.setMockInitialValues({
    'favorite_team_code': ?favoriteTeamCode,
  });
  final sharedPreferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
        standingRemoteDataSourceProvider.overrideWithValue(source),
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const MaterialApp(home: Scaffold(body: StandingSection())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the season year from the server', (tester) async {
    await _pump(tester, const _FakeStandings(seasonYear: 2027));

    expect(find.text('2027 정규시즌'), findsOneWidget);
    expect(find.textContaining('2026'), findsNothing);
  });

  testWidgets('hides the season when standings are empty', (tester) async {
    await _pump(tester, const _FakeStandings());

    expect(find.textContaining('정규시즌'), findsNothing);
  });

  testWidgets('hides the season when standings fail to load', (tester) async {
    await _pump(tester, const _FakeStandings(fails: true));
    // Riverpod 기본 재시도가 끝날 때까지 기다린다.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(minutes: 1));
    }
    await tester.pumpAndSettle();

    expect(find.text('순위를 불러오지 못했어요'), findsOneWidget);
    expect(find.textContaining('정규시즌'), findsNothing);
  });

  testWidgets('shows the MY team line with streak and last 10 games', (
    tester,
  ) async {
    await _pump(
      tester,
      const _FakeStandings(seasonYear: 2026, streak: '2승', last10: '7승0무3패'),
      favoriteTeamCode: 'LG',
    );

    expect(
      find.text('MY팀 LG  2승 중 · 최근 10경기 7승 3패', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('no MY team line without a MY team', (tester) async {
    await _pump(
      tester,
      const _FakeStandings(seasonYear: 2026, streak: '2승', last10: '7승0무3패'),
    );

    expect(find.textContaining('MY팀', findRichText: true), findsNothing);
  });

  testWidgets('drops the old hint text (A4)', (tester) async {
    await _pump(tester, const _FakeStandings(seasonYear: 2026));

    expect(find.textContaining('누르면'), findsNothing);
  });
}
