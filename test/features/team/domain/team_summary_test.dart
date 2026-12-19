import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/team/data/models/team_summary_model.dart';
import 'package:jikgwan/features/team/domain/entities/team_summary.dart';

import '../../../support/team_fixtures.dart';

TeamSummary _team(String code, int rank, {String gb = '0.0'}) =>
    TeamSummaryModel.fromJson(
      teamSummaryJson(teamCode: code, rank: rank, gamesBehind: gb),
    );

void main() {
  test('display getters', () {
    final team = _team('OB', 4, gb: '11.0');
    expect(team.rankText, '4위 · 게임차 11.0');
    expect(_team('LG', 1).rankText, '1위');
    expect(team.recordText, '64승 41패 3무');
    expect(team.winLossText, '64승 41패');
    expect(team.winRateText, '.610');
    expect(team.battingAverageText, '.279');
    expect(team.rankLabel, '4위');
    expect(team.reviewTitle, '4위 · 64승 41패 3무');
    expect(
      team.reviewShortStatsLine,
      startsWith('승률 .610 · 팀 타율 .279 · 평균자책 '),
    );
    expect(team.reviewStatsLine, contains(' · 득점 '));
  });

  test('topTeamsByRank sorts by rank', () {
    final teams = [
      _team('OB', 4),
      _team('LG', 1),
      _team('HH', 2),
      _team('SK', 3),
    ];
    expect(topTeamsByRank(teams).map((t) => t.teamCode), ['LG', 'HH', 'SK']);
  });

  test('championOf needs the last winner to be ranked first', () {
    final teams = [_team('HH', 2), _team('LG', 1)];
    expect(championOf(teams, 'LG')?.teamCode, 'LG');
    expect(championOf(teams, 'HH'), isNull);
    expect(championOf(teams, null), isNull);
  });
}
