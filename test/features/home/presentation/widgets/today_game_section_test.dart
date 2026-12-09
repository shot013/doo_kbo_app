import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/features/favorite_team/presentation/providers/favorite_team_providers.dart';
import 'package:jikgwan/features/game/data/datasources/game_remote_data_source.dart';
import 'package:jikgwan/features/game/data/models/game_model.dart';
import 'package:jikgwan/features/game/presentation/providers/game_providers.dart';
import 'package:jikgwan/features/home/presentation/widgets/today_game_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

class _NoGames extends GameDummyDataSource {
  const _NoGames();

  @override
  Future<List<GameModel>> getGames({int? seasonYear, String? gameDate}) async =>
      const [];
}

Future<Widget> _wrap({
  GameRemoteDataSource games = const GameDummyDataSource(),
}) async {
  SharedPreferences.setMockInitialValues({});
  final sharedPreferences = await SharedPreferences.getInstance();

  return ProviderScope(
    overrides: [
      networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
      gameRemoteDataSourceProvider.overrideWithValue(games),
      sharedPreferencesProvider.overrideWithValue(sharedPreferences),
    ],
    child: const MaterialApp(home: Scaffold(body: TodayGameSection())),
  );
}

void main() {
  testWidgets('shows today\'s games with starter pitchers', (tester) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();

    expect(find.text('오늘의 경기'), findsOneWidget);
    expect(find.text('LG'), findsOneWidget);
    expect(find.text('두산'), findsOneWidget);
  });

  testWidgets('filters to only the favorite team\'s game when one is set', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TodayGameSection)),
    );
    await container.read(favoriteTeamCodeProvider.notifier).select('SS');
    await tester.pumpAndSettle();

    expect(find.text('SSG'), findsOneWidget);
    expect(find.text('KIA'), findsOneWidget);
    expect(find.text('LG'), findsNothing);
    expect(find.text('두산'), findsNothing);
  });

  testWidgets('shows every game again after the favorite team is cleared', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TodayGameSection)),
    );
    await container.read(favoriteTeamCodeProvider.notifier).select('SS');
    await tester.pumpAndSettle();
    await container.read(favoriteTeamCodeProvider.notifier).select(null);
    await tester.pumpAndSettle();

    expect(find.text('LG'), findsOneWidget);
    expect(find.text('두산'), findsOneWidget);
    expect(find.text('SSG'), findsOneWidget);
    expect(find.text('KIA'), findsOneWidget);
  });

  testWidgets('header button says 고르기 without a MY team and 바꾸기 with one', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();
    expect(find.text('MY팀 고르기'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TodayGameSection)),
    );
    await container.read(favoriteTeamCodeProvider.notifier).select('SS');
    await tester.pumpAndSettle();

    expect(find.text('MY팀 바꾸기'), findsOneWidget);
    expect(find.text('MY팀 고르기'), findsNothing);
  });

  testWidgets('empty card names the MY team only when there is one', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TodayGameSection)),
    );
    // 더미 오늘 경기에 NC 경기가 없다.
    await container.read(favoriteTeamCodeProvider.notifier).select('NC');
    await tester.pumpAndSettle();

    expect(find.text('오늘은 MY팀 경기가 없어요'), findsOneWidget);
    expect(find.text('예정된 경기가 없는 날이에요'), findsOneWidget);
    expect(find.text('최근 경기 요약 보기'), findsOneWidget);
  });

  testWidgets('empty card without a MY team only says there is no game', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap(games: const _NoGames()));
    await tester.pumpAndSettle();

    expect(find.text('오늘은 경기가 없어요'), findsOneWidget);
    expect(find.textContaining('MY팀 경기'), findsNothing);
    expect(find.text('예정된 경기가 없는 날이에요'), findsNothing);
  });
}
