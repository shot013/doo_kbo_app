import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/standing/domain/entities/standing.dart';

Standing _standing({
  int rank = 2,
  String? gamesBehind = '1.5',
  String? streak,
  String? last10,
  String winRate = '0.600',
}) => Standing(
  seasonYear: 2026,
  teamCode: 'LG',
  teamName: 'LG 트윈스',
  rank: rank,
  gamesPlayed: 20,
  wins: 12,
  losses: 8,
  draws: 0,
  winRate: winRate,
  gamesBehind: gamesBehind,
  streak: streak,
  last10: last10,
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

  test('standings table cells (KAN-179 B6)', () {
    expect(_standing().winRateText, '.600');
    expect(_standing(winRate: '1.000').winRateText, '1.000');
    expect(_standing().gamesBehindText, '1.5');
    expect(_standing(rank: 1, gamesBehind: '0.0').gamesBehindText, '-');
    expect(_standing(gamesBehind: null).gamesBehindText, '-');
    expect(_standing(gamesBehind: '0').gamesBehindText, '-');
    expect(_standing().seasonTitle, '2026 정규시즌');
    expect(_standing().myTeamTitle, 'MY팀 LG');
  });

  test('isPostseasonRank keeps ranks up to 5', () {
    expect(_standing(rank: 5).isPostseasonRank, isTrue);
    expect(_standing(rank: 6).isPostseasonRank, isFalse);
  });

  test('ongoingStreakLabel counts a single game and draws', () {
    expect(_standing(streak: '2승').ongoingStreakLabel, '2승 중');
    expect(_standing(streak: '1패').ongoingStreakLabel, '1패 중');
    expect(_standing(streak: '3연승').ongoingStreakLabel, '3승 중');
    expect(_standing(streak: '1무').ongoingStreakLabel, '1무 중');
    expect(_standing(streak: '모름').ongoingStreakLabel, isNull);
    expect(_standing().ongoingStreakLabel, isNull);
  });

  test('last10Label spaces the KBO text and keeps draws only when present', () {
    expect(_standing(last10: '7승0무3패').last10Label, '최근 10경기 7승 3패');
    expect(_standing(last10: '6승1무3패').last10Label, '최근 10경기 6승 1무 3패');
    expect(_standing(last10: '6승 1무 3패').last10Label, '최근 10경기 6승 1무 3패');
    expect(_standing(last10: '7-3').last10Label, '최근 10경기 7-3');
    expect(_standing(last10: '').last10Label, isNull);
    expect(_standing().last10Label, isNull);
  });

  test('standingsHeroLine joins streak and last 10 games', () {
    expect(
      _standing(streak: '2승', last10: '7승0무3패').standingsHeroLine,
      '2승 중 · 최근 10경기 7승 3패',
    );
    expect(_standing(streak: '2승').standingsHeroLine, '2승 중');
    expect(_standing().standingsHeroLine, isNull);
  });
}
