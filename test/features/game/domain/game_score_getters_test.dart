import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/game.dart';
import 'package:jikgwan/features/game/domain/entities/game_status.dart';

Game _game(GameStatus status, {int? home = 3, int? away = 2}) => Game(
  id: 'g1',
  seasonYear: 2026,
  gameDate: '2026-04-18',
  scheduledAt: DateTime.utc(2026, 4, 18, 9, 30),
  stadium: '잠실',
  homeTeamCode: 'LG',
  homeTeamName: 'LG 트윈스',
  awayTeamCode: 'OB',
  awayTeamName: '두산 베어스',
  homeScore: home,
  awayScore: away,
  homeStarterPitcher: null,
  awayStarterPitcher: null,
  currentInning: null,
  status: status,
);

void main() {
  test('isLive is true only while the game is in progress', () {
    expect(_game(GameStatus.inProgress).isLive, isTrue);
    expect(_game(GameStatus.finished).isLive, isFalse);
    expect(_game(GameStatus.scheduled).isLive, isFalse);
  });

  test('hasScore needs a live or finished game with both scores', () {
    expect(_game(GameStatus.inProgress).hasScore, isTrue);
    expect(_game(GameStatus.finished).hasScore, isTrue);
    expect(_game(GameStatus.scheduled).hasScore, isFalse);
    expect(_game(GameStatus.cancelled).hasScore, isFalse);
    expect(_game(GameStatus.finished, away: null).hasScore, isFalse);
  });
}
