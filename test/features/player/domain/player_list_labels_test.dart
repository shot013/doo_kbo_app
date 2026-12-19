import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/constants/player_position.dart';
import 'package:jikgwan/features/player/domain/entities/player_list_title.dart';
import 'package:jikgwan/features/player/domain/entities/player_summary.dart';

const _player = PlayerSummary(
  id: '1',
  name: '문보경',
  teamCode: 'LG',
  teamName: 'LG 트윈스',
  position: PlayerPosition.infielder,
  backNumber: 2,
  primaryStat: '타율 .300',
);

void main() {
  test('listSubtitle uses the short team name and back number', () {
    expect(_player.listSubtitle, 'LG · 내야수 · No.2');
  });

  test('nameMatch finds the query inside the name', () {
    expect(_player.nameMatch('문'), (start: 0, end: 1));
    expect(_player.nameMatch(' 보경 '), (start: 1, end: 3));
    expect(_player.nameMatch('김'), isNull);
    expect(_player.nameMatch('  '), isNull);
  });

  test('playerListTitle follows search, team and position', () {
    expect(playerListTitle(searching: true, teamVisibleName: 'LG'), '검색 결과');
    expect(playerListTitle(searching: false), '전체 선수');
    expect(playerListTitle(searching: false, teamVisibleName: 'LG'), 'LG 선수');
    expect(
      playerListTitle(
        searching: false,
        teamVisibleName: 'LG',
        position: PlayerPosition.pitcher,
      ),
      'LG 투수',
    );
    expect(
      playerListTitle(searching: false, position: PlayerPosition.catcher),
      '포수',
    );
  });
}
