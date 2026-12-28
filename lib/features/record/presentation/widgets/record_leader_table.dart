import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../player/presentation/screens/player_detail_screen.dart';

/// 기록 표의 숫자 칸 하나. [width]는 보통 글자, [largeWidth]는 글자 크게일 때
/// 너비다. 첫 칸이 순위 기준 기록이라 크고 굵게, 나머지는 흐리게 쓴다.
class RecordColumn {
  const RecordColumn({
    required this.label,
    required this.width,
    required this.largeWidth,
  });

  final String label;
  final double width;
  final double largeWidth;
}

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

/// 타자·투수 기록 표 (KAN-179 B9, 예상도 full/06 records-*). 흰 카드 안에 머리글
/// 줄과 선수 줄(순위, 로고, 이름·팀, 기록 칸, 줄 끝 화살표). 1~3위 순위는 강조색.
/// 선수 상세가 없는 줄은 화살표 없이 스낵바로 알린다(KAN-130). 글자 크게에서는
/// 로고를 숨기고 칸을 줄이며, 넘치는 숫자는 칸 안에서 줄인다.
class RecordLeaderTable extends StatefulWidget {
  const RecordLeaderTable({
    super.key,
    required this.columns,
    required this.rows,
  });

  final List<RecordColumn> columns;
  final List<RecordLeaderRow> rows;

  static const double rankWidth = 26;
  static double trailingWidth(bool large) => large ? 18 : 24;

  /// 표 안 글자 확대 상한.
  static const double maxTextScale = 1.3;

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
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4),
            content: Text(recordNoDetailMessage),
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
    final large = isLargeText(context);
    final accent = HeroColors.of(context).accent;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: RecordLeaderTable.maxTextScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(child: _HeaderRow(columns: widget.columns)),
          for (final (index, row) in widget.rows.indexed) ...[
            if (index > 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(height: 1),
              ),
            // container: true를 주지 않는다. 화면 밖까지 이어지는 줄마다 접근성
            // 경계가 생기면 MY팀을 바꿀 때 Flutter가 null 오류를 던진다
            // (ERRORS.md 2026-12-28). 빼도 줄마다 한 항목으로 읽힌다.
            Semantics(
              button: true,
              label: row.semanticsLabel,
              excludeSemantics: true,
              onTap: () => unawaited(_openPlayer(row)),
              child: InkWell(
                onTap: () => unawaited(_openPlayer(row)),
                child: _Cells(
                  columns: widget.columns,
                  large: large,
                  height: 56,
                  rank: Text(
                    '${row.rank}',
                    maxLines: 1,
                    style: TextStyle(
                      color: row.rank <= 3 ? accent : AppColors.textMuted,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  player: _PlayerCell(row: row, large: large),
                  values: [
                    for (final (i, value) in row.values.indexed)
                      Text(
                        value,
                        maxLines: 1,
                        style: i == 0
                            ? const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              )
                            : const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 15,
                              ),
                      ),
                  ],
                  trailing: row.playerId == null
                      ? const SizedBox.shrink()
                      : const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textFaint,
                          size: 22,
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.columns});

  final List<RecordColumn> columns;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return _Cells(
      columns: columns,
      large: isLargeText(context),
      height: 36,
      rank: const SizedBox.shrink(),
      player: const Text('선수', style: style),
      values: [
        for (final (i, column) in columns.indexed)
          Text(
            column.label,
            maxLines: 1,
            style: i == 0
                ? style.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  )
                : style,
          ),
      ],
      trailing: const SizedBox.shrink(),
    );
  }
}

/// 한 줄의 칸 배치. 머리글 줄과 선수 줄이 같은 너비를 쓴다.
class _Cells extends StatelessWidget {
  const _Cells({
    required this.columns,
    required this.large,
    required this.height,
    required this.rank,
    required this.player,
    required this.values,
    required this.trailing,
  });

  final List<RecordColumn> columns;
  final bool large;
  final double height;
  final Widget rank;
  final Widget player;
  final List<Widget> values;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            SizedBox(
              width: RecordLeaderTable.rankWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: rank,
              ),
            ),
            Expanded(child: player),
            for (final (i, column) in columns.indexed) ...[
              // 칸마다 오른쪽 정렬이라 꽉 찬 값(`11승 10패`)이 앞 칸 숫자에
              // 붙어 한 값으로 읽히지 않게 늘 띄운다.
              if (i > 0) SizedBox(width: large ? 6 : 8),
              SizedBox(
                width: large ? column.largeWidth : column.width,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: values[i],
                ),
              ),
            ],
            SizedBox(
              width: RecordLeaderTable.trailingWidth(large),
              child: Align(alignment: Alignment.centerRight, child: trailing),
            ),
          ],
        ),
      ),
    );
  }
}

/// 로고와 이름·팀 두 줄. 글자 크게에서는 로고를 숨긴다.
class _PlayerCell extends StatelessWidget {
  const _PlayerCell({required this.row, required this.large});

  final RecordLeaderRow row;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (!large) ...[
          TeamLogo(teamCode: row.teamCode, size: 26),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                row.playerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              Text(
                row.teamName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
