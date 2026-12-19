import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/player_movement/data/models/player_movement_model.dart';
import 'package:jikgwan/features/player_movement/domain/entities/player_movement.dart';
import 'package:jikgwan/features/player_movement/domain/entities/player_movements.dart';

import '../movement_fixtures.dart';

void main() {
  final data = sampleMovements();

  group('PlayerMovements.team', () {
    final ob = data.team('OB');

    test('keeps FA eligibility in its own group, out of the counts', () {
      expect(ob.faEligible.map((m) => m.id), ['17-fae']);
      expect(ob.faEligibleSummary, '1명 · 양자격');
      expect(ob.recent(10).map((m) => m.id), isNot(contains('17-fae')));
    });

    test('counts every kind with a direction except rehab', () {
      expect(ob.incomingCount, 2);
      expect(ob.stayCount, 1);
      expect(ob.outgoingCount, 2);
    });

    test('puts every kind in join-and-stay or outgoing, newest first', () {
      expect(ob.joinAndStay.map((m) => m.id), [
        '10-in',
        '15-reg',
        '12-stay',
        '14-fa',
      ]);
      expect(ob.outgoing.map((m) => m.id), ['16-rehab', '11-out', '13-out']);
      expect(ob.recent(3).map((m) => m.id), ['10-in', '15-reg', '16-rehab']);
    });
  });

  test('league view keeps one row per move of every kind, newest first', () {
    expect(data.league.map((m) => m.id), [
      '10-in',
      '15-reg',
      '18-fae',
      '16-rehab',
      '11-in',
      '152-in',
      '12-stay',
      '17-fae',
      '13-out',
      '14-fa',
    ]);
  });

  group('recentLeague', () {
    test('keeps the last 7 days including today', () {
      final recent = data.recentLeague('2026-11-27');
      expect(recent.from, '2026-11-21');
      expect(recent.to, '2026-11-27');
      expect(recent.movements.map((m) => m.id), [
        '15-reg',
        '18-fae',
        '16-rehab',
        '11-in',
      ]);
      expect(recent.faEligible.map((m) => m.id), ['18-fae']);
      expect(recent.joinAndStay.map((m) => m.id), ['15-reg', '11-in']);
      expect(recent.outgoing.map((m) => m.id), ['16-rehab']);
      expect(recent.moves.map((m) => m.id), ['15-reg', '16-rehab', '11-in']);
      expect(
        recent.guideText,
        '최근 7일 (11.21 ~ 11.27) 이동이에요. 그 전 소식은 구단을 골라 보세요.',
      );
    });

    test('crosses month boundaries and can be empty', () {
      final recent = data.recentLeague('2026-12-20');
      expect(recent.from, '2026-12-14');
      expect(recent.movements, isEmpty);
      expect(RecentMovements.emptyText, '최근 7일 동안 이동이 없어요');
      expect(data.recentLeague('2026-12-02').from, '2026-11-26');
    });
  });

  test('kind chips filter by type', () {
    List<String> ids(MovementKind kind) =>
        data.league.where(kind.matches).map((m) => m.id).toList();
    expect(ids(MovementKind.all), hasLength(10));
    expect(ids(MovementKind.fa), [
      '10-in',
      '18-fae',
      '12-stay',
      '17-fae',
      '14-fa',
    ]);
    expect(ids(MovementKind.trade), ['11-in', '152-in']);
    expect(ids(MovementKind.release), ['13-out']);
    expect(ids(MovementKind.rehab), ['16-rehab']);
    expect(ids(MovementKind.registration), ['15-reg']);
    expect(ids(MovementKind.military), isEmpty);
    expect(MovementKind.values.map((k) => k.label), [
      '모든 이동',
      'FA',
      '트레이드',
      '드래프트·보상',
      '방출',
      '군 입대',
      '치료·재활',
      '등록·복귀',
    ]);
  });

  test('hero caption shows the stove league and the last scrape date', () {
    expect(data.updatedText, endsWith(' 업데이트'));
    // 수집 시각은 기기 시간대(UTC 07시라 어느 시간대든 12.01).
    expect(data.heroCaption(null), '2026-27 스토브리그 · 12.01 기준');
    expect(data.heroCaption('OB'), '두산 스토브리그 · 12.01 기준');
    expect(
      PlayerMovements(
        seasonYear: 2027,
        lastScrapedAt: null,
        movements: data.movements,
      ).heroCaption('OB'),
      '두산 스토브리그',
    );
  });

  test('hero count lines and list captions (KAN-179)', () {
    final team = data.team('OB');
    expect(
      team.countLine,
      '영입 ${team.incomingCount} · 잔류 ${team.stayCount} · '
      '이탈 ${team.outgoingCount}',
    );
    final recent = data.recentLeague('2026-11-28');
    expect(recent.countLine, '최근 7일 이동 ${recent.movements.length}명');

    final joined = data.movements.firstWhere((m) => m.id == '10-in');
    expect(joined.nameNote, '외야수');
    expect(joined.listCaption(league: false), 'KT에서 이적 · 11.28');
    expect(joined.listCaption(league: true), 'KT → 두산 · 11.28');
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
      expect(m('15-reg').typeLabel, '등록');
      expect(m('16-rehab').typeLabel, '치료·재활');
      expect(m('15-reg').tone, MovementTone.incoming);
      expect(m('16-rehab').tone, MovementTone.neutral);
      expect(m('10-out').tone, MovementTone.outgoing);
      expect(m('11-out').tone, MovementTone.outgoing);
      expect(m('13-out').tone, MovementTone.neutral);
      expect(m('12-stay').tone, MovementTone.stay);
      expect(m('17-fae').typeLabel, 'FA 자격');
      expect(m('17-fae').tone, MovementTone.faEligible);
      expect(m('17-fae').counted, isFalse);
    });

    test('captions', () {
      expect(m('10-in').teamViewCaption, 'KT에서 이적');
      expect(m('11-out').teamViewCaption, 'NC로 이적');
      expect(m('12-stay').teamViewCaption, '재계약');
      expect(m('13-out').teamViewCaption, '자유계약선수');
      expect(m('13-out').leagueViewCaption, '두산 자유계약선수');
      expect(m('15-reg').teamViewCaption, '소속선수 추가 등록');
      expect(m('15-reg').leagueViewCaption, '두산 소속선수 추가 등록');
      expect(m('16-rehab').leagueViewCaption, '두산 치료·재활명단');
      expect(m('17-fae').teamViewCaption, 'FA 자격취득');
      expect(m('18-fae').leagueViewCaption, 'LG FA 자격취득');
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

  test('without a category, captions fall back to the badge', () {
    final old = PlayerMovementModel.fromJson(
      movementJson(
        'y',
        team: 'HT',
        direction: 'out',
        type: 'release',
        other: null,
      ),
    );
    expect(old.category, isNull);
    expect(old.teamViewCaption, '');
    expect(old.leagueViewCaption, 'KIA 방출');
    final back = PlayerMovementModel.fromJson(
      movementJson('z', team: 'SS', type: 'reinstatement', other: null),
    );
    expect(back.type, MovementType.reinstatement);
    expect(back.typeLabel, '복귀');
    expect(back.counted, isTrue);
    expect(back.leagueViewCaption, '삼성 영입');
  });

  test('unknown type and direction parse safely', () {
    final odd = PlayerMovementModel.fromJson(
      movementJson('x', direction: 'sideways', type: 'new_kind', major: false),
    );
    expect(odd.type, MovementType.other);
    expect(odd.direction, isNull);
  });
}
