import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/theme/app_theme.dart';
import 'package:jikgwan/features/game/domain/entities/game_result.dart';
import 'package:jikgwan/features/game_summary/domain/entities/line_score.dart';
import 'package:jikgwan/features/game_summary/presentation/widgets/hero_line_score.dart';

const _game = GameResult(
  gameId: 'g',
  gameDate: '2026-11-08',
  stadium: '대구',
  homeTeamCode: 'SS',
  homeTeamName: '삼성 라이온즈',
  awayTeamCode: 'KT',
  awayTeamName: 'KT 위즈',
  homeScore: 12,
  awayScore: 1,
  bestPerformer: null,
  pitchers: [],
);

const _lineScore = LineScore(
  inningCount: 9,
  away: TeamLineScore(
    teamCode: 'KT',
    innings: [0, 0, 1, 0, 0, 0, 0, 0, 0],
    runs: 1,
    hits: 5,
    errors: 2,
    walks: 3,
  ),
  home: TeamLineScore(
    teamCode: 'SS',
    innings: [3, 0, 2, 0, 4, 0, 3, 0, null],
    runs: 12,
    hits: 14,
    errors: 0,
    walks: 11,
  ),
);

void main() {
  testWidgets('두 자리 R·H는 320dp 큰 글자에서도 넘치지 않고 따로 떨어진다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (width, scale) in [(320.0, 1.0), (320.0, 1.3), (360.0, 1.0)]) {
      tester.view.physicalSize = Size(width, 400);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light('SS'),
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 400),
              textScaler: TextScaler.linear(scale),
            ),
            child: const Scaffold(
              body: HeroLineScore(lineScore: _lineScore, game: _game),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '$width dp, $scale');

      final runs = tester.getRect(find.text('12'));
      final hits = tester.getRect(find.text('14'));
      expect(
        hits.left - runs.right,
        greaterThanOrEqualTo(4),
        reason: '$width dp, $scale',
      );
    }
  });
}
