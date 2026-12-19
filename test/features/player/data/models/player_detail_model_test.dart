import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/constants/player_position.dart';
import 'package:jikgwan/features/player/data/models/player_detail_model.dart';

import '../../../../support/player_fixtures.dart';

void main() {
  group('PlayerDetailModel.fromJson', () {
    test('parses statLines and vsTeamStats', () {
      final model = PlayerDetailModel.fromJson({
        ...playerSummaryJson(),
        'statLines': [
          {'label': '타율', 'value': '0.359'},
          {'label': '경기', 'value': '109'},
        ],
        'vsTeamStats': [
          {'teamCode': 'OB', 'teamName': '두산 베어스', 'games': 13, 'avg': '0.439'},
        ],
        'vsPitcherStats': [
          {
            'pitcherId': 68830,
            'pitcherName': '김정우',
            'pitcherTeamCode': 'OB',
            'atBats': 1,
            'hits': 1,
            'avg': '1.000',
          },
        ],
      });

      expect(model.position, PlayerPosition.outfielder);
      expect(model.statLines, hasLength(2));
      expect(model.statLines.first.label, '타율');
      expect(model.statLines.first.value, '0.359');
      expect(model.vsTeamStats, hasLength(1));
      expect(model.vsTeamStats.first.teamCode, 'OB');
      expect(model.vsTeamStats.first.games, 13);
      expect(model.vsTeamStats.first.avg, '0.439');
      expect(model.vsPitcherStats, hasLength(1));
      expect(model.vsPitcherStats.first.pitcherId, 68830);
      expect(model.vsPitcherStats.first.pitcherName, '김정우');
      expect(model.vsPitcherStats.first.pitcherTeamCode, 'OB');
      expect(model.vsPitcherStats.first.atBats, 1);
      expect(model.vsPitcherStats.first.hits, 1);
      expect(model.vsPitcherStats.first.avg, '1.000');
      expect(model.vsBatterStats, isEmpty);
    });

    test('parses vsBatterStats for pitchers', () {
      final model = PlayerDetailModel.fromJson({
        ...playerSummaryJson(
          id: '99001',
          name: '김광현',
          teamCode: 'SK',
          teamName: 'SSG 랜더스',
          position: 'pitcher',
          backNumber: 29,
        ),
        'vsBatterStats': [
          {
            'batterId': 54944,
            'batterName': '데이비슨',
            'batterTeamCode': 'NC',
            'atBats': 1,
            'strikeouts': 1,
            'strikeoutRate': '1.000',
          },
        ],
      });

      expect(model.vsBatterStats, hasLength(1));
      expect(model.vsBatterStats.first.batterId, 54944);
      expect(model.vsBatterStats.first.batterName, '데이비슨');
      expect(model.vsBatterStats.first.batterTeamCode, 'NC');
      expect(model.vsBatterStats.first.atBats, 1);
      expect(model.vsBatterStats.first.strikeouts, 1);
      expect(model.vsBatterStats.first.strikeoutRate, '1.000');
      expect(model.vsPitcherStats, isEmpty);
    });

    test('defaults statLines, vsTeamStats, vsPitcherStats, vsBatterStats to '
        'empty lists when missing', () {
      final model = PlayerDetailModel.fromJson(playerSummaryJson());

      expect(model.statLines, isEmpty);
      expect(model.vsTeamStats, isEmpty);
      expect(model.vsPitcherStats, isEmpty);
      expect(model.vsBatterStats, isEmpty);
      expect(model.seasonYear, isNull);
      expect(model.monthlyBattingStats, isEmpty);
      expect(model.monthlyPitchingStats, isEmpty);
    });

    test('parses seasonYear and monthly stats (KAN-176 응답)', () {
      final model = PlayerDetailModel.fromJson({
        ...playerSummaryJson(position: 'pitcher'),
        'seasonYear': 2026,
        'monthlyBattingStats': <dynamic>[],
        'monthlyPitchingStats': [
          {
            'months': [3, 4],
            'label': '3~4월',
            'games': 5,
            'inningsPitched': '28.1',
            'earnedRuns': 7,
            'era': '2.22',
            'lowSample': false,
          },
          {
            'months': [5],
            'label': '5월',
            'games': 0,
            'inningsPitched': '0.0',
            'earnedRuns': 0,
            'era': null,
            'lowSample': false,
          },
          {
            'months': [6],
            'label': '6월',
            'games': 1,
            'inningsPitched': '0.0',
            'earnedRuns': 2,
            'era': null,
            'lowSample': true,
          },
        ],
      });

      expect(model.seasonYear, 2026);
      expect(model.monthlyBattingStats, isEmpty);
      expect(model.monthlyPitchingStats, hasLength(3));
      final first = model.monthlyPitchingStats.first;
      expect(first.months, [3, 4]);
      expect(first.label, '3~4월');
      expect(first.era, '2.22');
      expect(first.detail, '5경기 · 28⅓이닝 · 7자책');
      expect(model.monthlyPitchingStats[1].era, isNull);
      expect(model.monthlyPitchingStats[2].lowSample, isTrue);
      expect(model.monthlyPitchingStats[2].emptyBasis, '이닝 없음');
    });

    test('parses monthly batting stats', () {
      final model = PlayerDetailModel.fromJson({
        ...playerSummaryJson(),
        'monthlyBattingStats': [
          {
            'months': [7],
            'label': '7월',
            'games': 23,
            'atBats': 87,
            'hits': 31,
            'avg': '0.356',
            'lowSample': false,
          },
        ],
        'monthlyPitchingStats': <dynamic>[],
      });

      final july = model.monthlyBattingStats.single;
      expect(july.avg, '0.356');
      expect(july.detail, '23경기 · 87타수 31안타');
    });
  });
}
