import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../player/presentation/screens/player_detail_screen.dart';

/// 기록 표의 숫자 칸 하나. [flex]는 선수 칸(20)에 대한 비율이다.
class RecordColumn {
  const RecordColumn({required this.label, required this.flex});

  final String label;
  final int flex;
}

/// 기록 표의 선수 줄 하나. [values]는 [RecordColumn] 순서대로 화면에 보일 값,
/// [valueSemantics]는 화면 읽어 주기용 값(예: `타율 .352`)이다.
class RecordLeaderRow {
  const RecordLeaderRow({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.teamCode,
    required this.teamName,
    required this.values,
    required this.valueSemantics,
  });

  final int rank;
  final int? playerId;
  final String playerName;
  final String teamCode;
  final String teamName;
  final List<String> values;
  final List<String> valueSemantics;

  String get semanticsLabel {
    final label = [
      '$rank위',
      playerName,
      teamName,
      ...valueSemantics,
    ].join(', ');
    return playerId == null ? '$label, 상세 기록 준비 중' : label;
  }
}

const recordNoDetailMessage = '이 선수의 상세 기록은 아직 준비되지 않았어요';

/// 타자·투수 기록 표 (KAN-130, 예상도 06-spec). 줄 끝 화살표 + 줄 구분선 +
/// 눌림 반응은 순위표와 같고, 선수 상세가 없는 줄은 화살표 없이 스낵바로 알린다.
/// 순위와 숫자 칸은 표 전체가 같은 글자 크기를 쓰고, 넘치면 함께 줄인다.
class RecordLeaderTable extends StatefulWidget {
  const RecordLeaderTable({
    super.key,
    required this.columns,
    required this.rows,
  });

  final List<RecordColumn> columns;
  final List<RecordLeaderRow> rows;

  static const double rankWidth = 28;
  static const double trailingWidth = 18;
  static const int playerFlex = 20;
  static const EdgeInsets rowPadding = EdgeInsets.fromLTRB(4, 10, 0, 10);
  static const EdgeInsets headerPadding = EdgeInsets.only(left: 4);

  /// 표 안 글자 확대 상한 (예상도 06-spec "큰 글자").
  static const double maxTextScale = 1.3;

  static const TextStyle headerStyle = TextStyle(
    color: AppColors.textMuted,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle cellStyle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
  );

  @override
  State<RecordLeaderTable> createState() => _RecordLeaderTableState();
}

class _RecordLeaderTableState extends State<RecordLeaderTable> {
  // 빠르게 두 번 눌러도 선수 상세는 한 번만 연다.
  bool _opening = false;

  Future<void> _openPlayer(RecordLeaderRow row) async {
    final playerId = row.playerId;
    if (playerId == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceHigh,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4),
            content: Text(
              recordNoDetailMessage,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
            ),
          ),
        );
      return;
    }
    if (_opening) return;
    _opening = true;
    try {
      await context.pushNamed<void>(
        PlayerDetailScreen.routeName,
        pathParameters: {'id': playerId.toString()},
      );
    } finally {
      if (mounted) _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.rows.every(
        (row) =>
            row.values.length == widget.columns.length &&
            row.valueSemantics.length == widget.columns.length,
      ),
      'RecordLeaderRow.values/valueSemantics must match columns',
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: RecordLeaderTable.maxTextScale,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaler = MediaQuery.textScalerOf(context);
          // 화면에 그릴 글꼴(테마의 Pretendard)로 재야 칸에 맞는지 알 수 있다.
          final defaultStyle = DefaultTextStyle.of(context).style;
          final widths = recordColumnWidths(
            tableWidth: constraints.maxWidth,
            flexes: [for (final column in widget.columns) column.flex],
          );
          final headerStyle = _shrunk(
            RecordLeaderTable.headerStyle,
            recordFitScale(
              columns: [
                ['순위'],
                for (final column in widget.columns) [column.label],
              ],
              widths: widths,
              style: defaultStyle.merge(RecordLeaderTable.headerStyle),
              textScaler: scaler,
            ),
          );
          final cellStyle = _shrunk(
            RecordLeaderTable.cellStyle,
            recordFitScale(
              columns: [
                [for (final row in widget.rows) '${row.rank}'],
                for (var i = 0; i < widget.columns.length; i++)
                  [for (final row in widget.rows) row.values[i]],
              ],
              widths: widths,
              style: defaultStyle.merge(RecordLeaderTable.cellStyle),
              textScaler: scaler,
            ),
          );

          return Column(
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: RecordLeaderTable.headerPadding,
                  child: _buildRow(
                    rank: _numberText('순위', headerStyle, TextAlign.start),
                    player: const SizedBox.shrink(),
                    values: [
                      for (final column in widget.columns)
                        _numberText(column.label, headerStyle),
                    ],
                    trailing: const SizedBox.shrink(),
                  ),
                ),
              ),
              const Divider(color: AppColors.surfaceHigh, height: 16),
              for (final row in widget.rows) ...[
                Semantics(
                  container: true,
                  button: true,
                  label: row.semanticsLabel,
                  excludeSemantics: true,
                  onTap: () => unawaited(_openPlayer(row)),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => unawaited(_openPlayer(row)),
                      child: Padding(
                        padding: RecordLeaderTable.rowPadding,
                        child: _buildRow(
                          rank: _numberText(
                            '${row.rank}',
                            cellStyle,
                            TextAlign.start,
                          ),
                          player: _PlayerBadge(row: row),
                          values: [
                            for (final value in row.values)
                              _numberText(value, cellStyle),
                          ],
                          trailing: row.playerId == null
                              ? const SizedBox.shrink()
                              : const Icon(
                                  Icons.chevron_right,
                                  color: AppColors.textMuted,
                                  size: 18,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(color: AppColors.surfaceHigh, height: 1),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildRow({
    required Widget rank,
    required Widget player,
    required List<Widget> values,
    required Widget trailing,
  }) {
    return Row(
      children: [
        SizedBox(width: RecordLeaderTable.rankWidth, child: rank),
        Expanded(flex: RecordLeaderTable.playerFlex, child: player),
        for (var i = 0; i < widget.columns.length; i++)
          Expanded(flex: widget.columns[i].flex, child: values[i]),
        SizedBox(width: RecordLeaderTable.trailingWidth, child: trailing),
      ],
    );
  }

  static TextStyle _shrunk(TextStyle style, double scale) =>
      scale >= 1 ? style : style.copyWith(fontSize: style.fontSize! * scale);

  static Widget _numberText(
    String text,
    TextStyle style, [
    TextAlign align = TextAlign.center,
  ]) {
    return Text(
      text,
      style: style,
      textAlign: align,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.clip,
    );
  }
}

/// 순위 칸과 숫자 칸의 너비(dp). 첫 값이 순위 칸이고 나머지는 [flexes] 순서다.
@visibleForTesting
List<double> recordColumnWidths({
  required double tableWidth,
  required List<int> flexes,
}) {
  final flexible =
      tableWidth -
      RecordLeaderTable.rowPadding.horizontal -
      RecordLeaderTable.rankWidth -
      RecordLeaderTable.trailingWidth;
  final unit =
      math.max(0.0, flexible) /
      (RecordLeaderTable.playerFlex + flexes.fold<int>(0, (a, b) => a + b));
  return [RecordLeaderTable.rankWidth, for (final flex in flexes) flex * unit];
}

/// [columns]의 모든 글자가 [widths] 칸에 한 줄로 들어가도록 표 전체에 함께 쓸
/// 글자 크기 배율(1 이하). 칸마다 따로 줄이지 않고 가장 빽빽한 칸에 맞춘다.
@visibleForTesting
double recordFitScale({
  required List<List<String>> columns,
  required List<double> widths,
  required TextStyle style,
  required TextScaler textScaler,
}) {
  var scale = 1.0;
  for (var i = 0; i < columns.length; i++) {
    for (final text in columns[i]) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final textWidth = painter.width;
      painter.dispose();
      if (textWidth > widths[i] && textWidth > 0) {
        // 반올림 오차로 마지막 글자가 잘리지 않게 조금 더 줄인다.
        scale = math.min(scale, widths[i] / textWidth * 0.98);
      }
    }
  }
  return scale;
}

class _PlayerBadge extends StatelessWidget {
  const _PlayerBadge({required this.row});

  final RecordLeaderRow row;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TeamLogo(teamCode: row.teamCode, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                row.playerName,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                row.teamName,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
