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
  const _FakeStandings({this.seasonYear, this.fails = false});

  /// null이면 빈 순위.
  final int? seasonYear;
  final bool fails;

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
        streak: null,
        last10: null,
        homeRecord: null,
        awayRecord: null,
      ),
    ];
  }
}

Future<void> _pump(WidgetTester tester, _FakeStandings source) async {
  SharedPreferences.setMockInitialValues({});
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

    expect(find.text('2027'), findsOneWidget);
    expect(find.text('2026'), findsNothing);
    expect(find.text('정규시즌'), findsOneWidget);
  });

  testWidgets('hides the year when standings are empty', (tester) async {
    await _pump(tester, const _FakeStandings());

    expect(find.textContaining('20'), findsNothing);
    expect(find.text('정규시즌'), findsOneWidget);
  });

  testWidgets('hides the year when standings fail to load', (tester) async {
    await _pump(tester, const _FakeStandings(fails: true));

    expect(find.text('순위 정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(find.textContaining('20'), findsNothing);
    expect(find.text('정규시즌'), findsOneWidget);
  });
}
