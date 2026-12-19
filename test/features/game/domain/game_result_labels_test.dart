import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/game_result.dart';
import 'package:jikgwan/features/game/domain/entities/pitcher_decision.dart';
import 'package:jikgwan/features/game/domain/entities/pitcher_decision_type.dart';

PitcherDecision _pitcher(PitcherDecisionType type, String name) =>
    PitcherDecision(
      decision: type,
      playerName: name,
      teamCode: 'LG',
      inningsPitched: null,
      earnedRuns: null,
      strikeoutsPitched: null,
      era: null,
    );

GameResult _result(
  List<PitcherDecision> pitchers, {
  String? stadium = '잠실',
  int awayScore = 3,
}) => GameResult(
  gameId: 'g',
  gameDate: '2026-04-17',
  stadium: stadium,
  homeTeamCode: 'LG',
  homeTeamName: 'LG 트윈스',
  awayTeamCode: 'OB',
  awayTeamName: '두산 베어스',
  homeScore: 5,
  awayScore: awayScore,
  bestPerformer: null,
  pitchers: pitchers,
);

void main() {
  test('scoreLineLabel puts the away team first', () {
    expect(_result(const []).scoreLineLabel, '두산 3 : 5 LG');
  });

  test('decisionsLabel orders win, loss, save and leaves out holds', () {
    final result = _result([
      _pitcher(PitcherDecisionType.save, '유영찬'),
      _pitcher(PitcherDecisionType.hold, '김진성'),
      _pitcher(PitcherDecisionType.loss, '곽빈'),
      _pitcher(PitcherDecisionType.win, '임찬규'),
    ]);
    expect(result.decisionsLabel, '승 임찬규 · 패 곽빈 · 세 유영찬');
    expect(
      _result([_pitcher(PitcherDecisionType.win, '임찬규')]).decisionsLabel,
      '승 임찬규',
    );
    expect(_result(const []).decisionsLabel, '');
  });

  test('summaryMetaLabel adds the stadium, the end and every hold', () {
    final result = _result([
      _pitcher(PitcherDecisionType.hold, '김진성'),
      _pitcher(PitcherDecisionType.save, '유영찬'),
      _pitcher(PitcherDecisionType.loss, '곽빈'),
      _pitcher(PitcherDecisionType.win, '임찬규'),
      _pitcher(PitcherDecisionType.hold, '박명근'),
    ]);
    expect(
      result.summaryMetaLabel,
      '잠실 · 경기 종료 · 승 임찬규 · 패 곽빈 · 세 유영찬 · 홀 김진성 · 홀 박명근',
    );
    expect(_result(const [], stadium: null).summaryMetaLabel, '경기 종료');
  });

  test('isWinner is false for both teams on a draw', () {
    expect(_result(const []).isWinner('LG'), isTrue);
    expect(_result(const []).isWinner('OB'), isFalse);
    expect(_result(const [], awayScore: 5).isWinner('LG'), isFalse);
    expect(_result(const [], awayScore: 5).isWinner('OB'), isFalse);
  });
}
