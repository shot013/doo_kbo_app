import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/data/models/game_result_model.dart';
import 'package:jikgwan/features/game/domain/entities/game.dart';
import 'package:jikgwan/features/game/domain/entities/game_status.dart';
import 'package:jikgwan/features/home/domain/entities/recent_results_order.dart';
import 'package:jikgwan/features/home/domain/entities/today_games.dart';

Game _game(
  String id,
  String home,
  String away, {
  GameStatus status = GameStatus.scheduled,
}) => Game(
  id: id,
  seasonYear: 2026,
  gameDate: '2026-04-18',
  scheduledAt: DateTime.utc(2026, 4, 18, 9, 30),
  stadium: null,
  homeTeamCode: home,
  homeTeamName: home,
  awayTeamCode: away,
  awayTeamName: away,
  homeScore: null,
  awayScore: null,
  homeStarterPitcher: null,
  awayStarterPitcher: null,
  currentInning: null,
  status: status,
);

GameResultModel _result(String id, String home, String away) => GameResultModel(
  gameId: id,
  gameDate: '2026-04-17',
  stadium: null,
  homeTeamCode: home,
  homeTeamName: home,
  awayTeamCode: away,
  awayTeamName: away,
  homeScore: 1,
  awayScore: 0,
  bestPerformer: null,
  pitchers: const [],
);

void main() {
  final games = [
    _game('a', 'HH', 'KT'),
    _game('b', 'OB', 'LG'),
    _game('c', 'SS', 'HT'),
  ];

  group('TodayGames.split', () {
    test('without a MY team every game is a main card', () {
      final split = TodayGames.split(games, null);
      expect(split.hasMyTeam, isFalse);
      expect(split.myGames, games);
      expect(split.otherGames, isEmpty);
      expect(split.needsNextGame, isFalse);
    });

    test('with a MY team its games come first and the rest fold away', () {
      final split = TodayGames.split(games, 'LG');
      expect(split.myGames.map((g) => g.id), ['b']);
      expect(split.otherGames.map((g) => g.id), ['a', 'c']);
      expect(split.needsNextGame, isFalse);
    });

    test('a doubleheader keeps both MY team games', () {
      final split = TodayGames.split([...games, _game('d', 'OB', 'LG')], 'LG');
      expect(split.myGames.map((g) => g.id), ['b', 'd']);
    });

    test('needs the next game when MY team has no game or only cancelled', () {
      expect(TodayGames.split(games, 'NC').needsNextGame, isTrue);
      expect(
        TodayGames.split([
          _game('b', 'OB', 'LG', status: GameStatus.cancelled),
          _game('d', 'OB', 'LG', status: GameStatus.postponed),
        ], 'LG').needsNextGame,
        isTrue,
      );
      expect(
        TodayGames.split([
          _game('b', 'OB', 'LG', status: GameStatus.cancelled),
          _game('d', 'OB', 'LG'),
        ], 'LG').needsNextGame,
        isFalse,
      );
    });
  });

  test('attendButtonLabel keeps 오늘 직관해요 before the end', () {
    final scheduled = _game('a', 'OB', 'LG');
    final live = _game('a', 'OB', 'LG', status: GameStatus.inProgress);
    final finished = _game('a', 'OB', 'LG', status: GameStatus.finished);
    expect(attendButtonLabel(scheduled, attended: false), '오늘 직관해요');
    expect(attendButtonLabel(scheduled, attended: true), '오늘 직관해요');
    expect(attendButtonLabel(live, attended: true), '오늘 직관해요');
    expect(attendButtonLabel(finished, attended: false), '이 경기 직관했어요');
    expect(attendButtonLabel(finished, attended: true), '직관한 경기예요');
  });

  group('myTeamResultsFirst (B7)', () {
    final results = [
      _result('a', 'HH', 'KT'),
      _result('b', 'OB', 'LG'),
      _result('c', 'SS', 'HT'),
    ];

    test('moves MY team results to the front and keeps the rest in order', () {
      expect(myTeamResultsFirst(results, 'LG').map((r) => r.gameId), [
        'b',
        'a',
        'c',
      ]);
    });

    test('keeps the order without a MY team', () {
      expect(myTeamResultsFirst(results, null), results);
    });
  });
}
