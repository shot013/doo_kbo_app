import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/standing/domain/entities/standing.dart';

Standing _standing({
  int rank = 2,
  String? gamesBehind = '1.5',
  String? streak,
}) => Standing(
  seasonYear: 2026,
  teamCode: 'LG',
  teamName: 'LG 트윈스',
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

void main() {
  test('gamesBehindLabel is left out for the leader and empty values', () {
    expect(_standing().gamesBehindLabel, '게임차 1.5');
    expect(_standing(rank: 1, gamesBehind: '0').gamesBehindLabel, isNull);
    expect(_standing(gamesBehind: '-').gamesBehindLabel, isNull);
    expect(_standing(gamesBehind: '0.0').gamesBehindLabel, isNull);
    expect(_standing(gamesBehind: null).gamesBehindLabel, isNull);
  });

  test('streakLabel reads the KBO column and skips a single game', () {
    expect(_standing(streak: '2승').streakLabel, '2연승');
    expect(_standing(streak: '3패').streakLabel, '3연패');
    expect(_standing(streak: '11연패').streakLabel, '11연패');
    expect(_standing(streak: '1승').streakLabel, isNull);
    expect(_standing(streak: '1무').streakLabel, isNull);
    expect(_standing(streak: '').streakLabel, isNull);
    expect(_standing().streakLabel, isNull);
  });

  test('isWinStreak only for a winning streak', () {
    expect(_standing(streak: '4승').isWinStreak, isTrue);
    expect(_standing(streak: '3패').isWinStreak, isFalse);
    expect(_standing().isWinStreak, isFalse);
  });

  test('home top panel labels (KAN-179)', () {
    expect(_standing().rankLabel, '2위');
    expect(_standing().gamesBehindShortLabel, '1.5경기 차');
    expect(_standing(rank: 1, gamesBehind: '0').gamesBehindShortLabel, isNull);
    expect(_standing(streak: '2승').heroSubLabel, '1.5경기 차 · 2연승');
    expect(
      _standing(rank: 1, gamesBehind: '0', streak: '4승').heroSubLabel,
      '4연승',
    );
    expect(_standing(gamesBehind: null).heroSubLabel, isNull);
  });
}
