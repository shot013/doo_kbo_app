import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/game_result.dart';
import 'package:jikgwan/features/game/domain/entities/pitcher_decision.dart';
import 'package:jikgwan/features/game/domain/entities/pitcher_decision_type.dart';
import 'package:jikgwan/features/home/presentation/widgets/recent_game_section.dart';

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

GameResult _result(List<PitcherDecision> pitchers) => GameResult(
  gameId: 'g',
  gameDate: '2026-04-17',
  stadium: '잠실',
  homeTeamCode: 'LG',
  homeTeamName: 'LG 트윈스',
  awayTeamCode: 'OB',
  awayTeamName: '두산 베어스',
  homeScore: 5,
  awayScore: 3,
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

  test('recentResultsTitle says yesterday only for the day before', () {
    final today = DateTime(2026, 4, 18, 12);
    expect(recentResultsTitle('2026-04-17', today: today), '어제 결과');
    expect(recentResultsTitle('2026-04-16', today: today), '최근 경기 결과');
    expect(recentResultsTitle(null, today: today), '최근 경기 결과');
  });
}
