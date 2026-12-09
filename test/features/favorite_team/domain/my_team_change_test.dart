import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/favorite_team/domain/entities/my_team_change.dart';

void main() {
  test('says the team was set when there was no MY team', () {
    const change = MyTeamChange(previous: null, next: 'LG');
    expect(change.message, 'MY팀을 LG로 정했어요');
  });

  test('says which team it changed from', () {
    const change = MyTeamChange(previous: 'OB', next: 'LG');
    expect(change.message, 'MY팀을 두산에서 LG로 바꿨어요');
  });

  test('uses 으로 after a team name ending in a final consonant', () {
    const change = MyTeamChange(previous: 'LG', next: 'OB');
    expect(change.message, 'MY팀을 LG에서 두산으로 바꿨어요');
  });

  test('says the MY team was cleared', () {
    const change = MyTeamChange(previous: 'LG', next: null);
    expect(change.message, 'MY팀을 해제했어요');
  });
}
