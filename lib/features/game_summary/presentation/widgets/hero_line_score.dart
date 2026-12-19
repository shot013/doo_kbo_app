import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/hero_colors.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../domain/entities/line_score.dart';

/// 위쪽 면 안의 점수표 (KAN-179 A8, 예상도 full/04). 원정 위·홈 아래, 이닝 열은
/// 남는 폭을 나눠 쓰고 연장으로 좁아지면 가로로 넘긴다.
class HeroLineScore extends StatelessWidget {
  const HeroLineScore({required this.lineScore, required this.game, super.key});

  final LineScore lineScore;
  final GameResult game;

  static const double _headerHeight = 20;
  static const double _rowHeight = 28;
  static const double _teamWidth = 44;
  static const double _minInningWidth = 13;
  static const double _runsWidth = 28;
  static const double _totalWidth = 22;

  /// 두 자리 R과 H(`12` `14`)가 붙어 한 값으로 읽히지 않게 띄우는 간격.
  static const double _runsGap = 4;

  /// 글자 크게에서도 점수표가 한 화면에 들어가도록 1.15배까지만 키운다.
  static const double _maxTextScale = 1.15;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final teams = [lineScore.away, lineScore.home];
    final count = lineScore.inningCount;
    final textScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: _maxTextScale);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: hero.glass,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _teamWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: _headerHeight),
                  for (final team in teams)
                    SizedBox(
                      height: _rowHeight,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          game.visibleNameOf(team.teamCode),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cellWidth = math.max(
                    _minInningWidth,
                    constraints.maxWidth / count,
                  );
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      children: [
                        _row(_headerHeight, [
                          for (final header in lineScore.inningHeaders)
                            _cell(header, cellWidth, _headerStyle),
                        ]),
                        for (final team in teams)
                          _row(_rowHeight, [
                            for (final (index, value)
                                in team.inningCells(count).indexed)
                              _cell(
                                value,
                                cellWidth,
                                _inningStyle(
                                  scored: team.runsInInning(index + 1) > 0,
                                ),
                              ),
                          ]),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 6),
            Column(
              children: [
                _row(_headerHeight, [
                  _cell('R', _runsWidth, _headerStyle),
                  const SizedBox(width: _runsGap),
                  for (final header in const ['H', 'E', 'B'])
                    _cell(header, _totalWidth, _headerStyle),
                ]),
                for (final team in teams)
                  _row(_rowHeight, [
                    _cell('${team.runs}', _runsWidth, _runsStyle),
                    const SizedBox(width: _runsGap),
                    for (final value in [team.hits, team.errors, team.walks])
                      _cell('$value', _totalWidth, _totalStyle),
                  ]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const _headerStyle = TextStyle(fontSize: 12);

  static const _runsStyle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w900,
  );

  static const _totalStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
  );

  /// 점수가 난 이닝만 굵게.
  static TextStyle _inningStyle({required bool scored}) {
    return TextStyle(
      fontSize: 15,
      fontWeight: scored ? FontWeight.w700 : FontWeight.w500,
    );
  }

  static Widget _row(double height, List<Widget> cells) => SizedBox(
    height: height,
    child: Row(children: cells),
  );

  /// 칸보다 긴 값(연장 머리글, 세 자리 안타 등)은 칸 안에서 줄여 옆 칸과
  /// 겹치지 않게 한다.
  static Widget _cell(String text, double width, TextStyle style) => SizedBox(
    width: width,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      ),
    ),
  );
}
