import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/player_movement/data/models/player_movement_model.dart';
import 'package:jikgwan/features/player_movement/domain/entities/player_movement.dart';

import '../movement_fixtures.dart';

void main() {
  final data = sampleMovements();

  group('PlayerMovements.team', () {
    final ob = data.team('OB');

    test('counts only major moves with a direction', () {
      expect(ob.incomingCount, 1);
      expect(ob.stayCount, 1);
      expect(ob.outgoingCount, 1);
    });

    test('splits join-and-stay, outgoing and folded, newest first', () {
      expect(ob.joinAndStay.map((m) => m.id), ['10-in', '12-stay', '14-fa']);
      expect(ob.outgoing.map((m) => m.id), ['11-out']);
      expect(ob.folded.map((m) => m.id), ['13-out']);
      expect(ob.foldedTitle, '방출 · 군 입대 등 1명');
      expect(ob.recent(3).map((m) => m.id), ['10-in', '11-out', '12-stay']);
    });
  });

  test('league view keeps one row per move, newest first', () {
    expect(data.league.map((m) => m.id), [
      '10-in',
      '11-in',
      '152-in',
      '12-stay',
      '14-fa',
    ]);
  });

  test('header shows the season and the last scrape date', () {
    expect(data.headerText, startsWith('2027 시즌 대비 · 12.01'));
  });

  group('PlayerMovement labels', () {
    PlayerMovement m(String id) => data.movements.firstWhere((m) => m.id == id);

    test('badges', () {
      expect(m('10-in').typeLabel, 'FA 영입');
      expect(m('12-stay').typeLabel, 'FA 잔류');
      expect(m('10-out').typeLabel, 'FA 이적');
      expect(m('14-fa').typeLabel, 'FA 계약');
      expect(m('11-out').typeLabel, '트레이드');
      expect(m('13-out').typeLabel, '방출');
    });

    test('captions', () {
      expect(m('10-in').teamViewCaption, 'KT에서 이적');
      expect(m('11-out').teamViewCaption, 'NC로 이적');
      expect(m('12-stay').teamViewCaption, '재계약');
      expect(m('13-out').teamViewCaption, '');
      expect(m('152-in').leagueViewCaption, '키움 → 롯데');
      expect(m('12-stay').leagueViewCaption, '두산 재계약');
      expect(m('11-out').titleText, '이투수 · 투수');
    });

    test('draft pick trade shows its detail', () {
      final pick = PlayerMovementModel.fromJson(
        movementJson(
          '9-in',
          name: '신인 지명권',
          position: '지명권',
          detail: '2027 신인드래프트 3R',
        ),
      );
      expect(pick.titleText, '신인 지명권 · 2027 신인드래프트 3R');
    });
  });

  test('withRo follows the final consonant', () {
    expect(withRo('롯데'), '롯데로');
    expect(withRo('삼성'), '삼성으로');
    expect(withRo('키움'), '키움으로');
    expect(withRo('서울'), '서울로');
    expect(withRo('NC'), 'NC로');
  });

  test('unknown type and direction parse safely', () {
    final odd = PlayerMovementModel.fromJson(
      movementJson('x', direction: 'sideways', type: 'new_kind', major: false),
    );
    expect(odd.type, MovementType.other);
    expect(odd.direction, isNull);
  });
}
