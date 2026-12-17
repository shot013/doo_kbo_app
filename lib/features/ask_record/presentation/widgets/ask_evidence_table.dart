import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/ask_table.dart';

/// 답 카드의 근거 표 (S5, 예상도 02 ③·05 ③④·06).
///
/// 열 폭의 합이 카드 안쪽 폭보다 작으면 첫 열이 남는 폭을 갖는다. 넘으면 앞쪽
/// 글자 열(최대 2개)을 왼쪽에 고정하고 나머지를 가로로 밀며, 민 뒤에는 열
/// 경계에서 멈춘다. 표 안 글자는 기록 탭 표처럼 1.3배까지만 커진다.
class AskEvidenceTable extends StatelessWidget {
  const AskEvidenceTable({required this.table, super.key});

  static const maxTextScale = 1.3;
  static const headerHeight = 30.0;
  static const rowHeight = 40.0;
  static const columnGap = 12.0;
  static const scrollHint = '표를 옆으로 밀면 나머지 기록이 보여요';

  static const headerStyle = TextStyle(
    color: AppColors.textMuted,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const cellStyle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  final AskTable table;

  @override
  Widget build(BuildContext context) {
    if (table.isEmpty) return const SizedBox.shrink();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final widths = _naturalWidths(context);
          final total = widths.fold<double>(0, (sum, w) => sum + w);
          if (total <= constraints.maxWidth) {
            _spreadLeftover(widths, constraints.maxWidth - total);
            return _FittedTable(table: table, widths: widths);
          }
          return _ScrollingTable(
            table: table,
            widths: widths,
            maxWidth: constraints.maxWidth,
          );
        },
      ),
    );
  }

  /// 남는 폭은 첫 열(선수·팀 이름)에 2/3, 나머지 열에 고르게 나눠 숫자가 한쪽에 몰리지 않게 한다.
  static void _spreadLeftover(List<double> widths, double leftover) {
    if (widths.length == 1) {
      widths[0] += leftover;
      return;
    }
    widths[0] += leftover * 2 / 3;
    final rest = leftover / 3 / (widths.length - 1);
    for (var i = 1; i < widths.length; i++) {
      widths[i] += rest;
    }
  }

  /// 열마다 머리글과 값 가운데 가장 긴 글자의 폭 + 열 사이 간격(마지막 열 제외).
  List<double> _naturalWidths(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        textScaler: scaler,
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return [
      for (var i = 0; i < table.columns.length; i++)
        [
              measure(table.columns[i].label, headerStyle),
              for (final row in table.rows) measure(row[i], cellStyle),
            ].reduce(math.max).ceilToDouble() +
            (i < table.columns.length - 1 ? columnGap : 0),
    ];
  }
}

/// 한 칸. 글자 열은 왼쪽, 숫자 열은 오른쪽에 맞추고 넘치면 말줄임표.
class _Cell extends StatelessWidget {
  const _Cell({
    required this.text,
    required this.width,
    required this.isNumber,
    required this.isHeader,
    required this.gapAfter,
  });

  final String text;
  final double width;
  final bool isNumber;
  final bool isHeader;
  final bool gapAfter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: isHeader
          ? AskEvidenceTable.headerHeight
          : AskEvidenceTable.rowHeight,
      child: Padding(
        padding: EdgeInsets.only(
          right: gapAfter ? AskEvidenceTable.columnGap : 0,
        ),
        child: Align(
          alignment: isNumber ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: isHeader
                ? AskEvidenceTable.headerStyle
                : AskEvidenceTable.cellStyle,
          ),
        ),
      ),
    );
  }
}

/// 줄 아래 선(surfaceHigh).
const _rowDivider = BoxDecoration(
  border: Border(bottom: BorderSide(color: AppColors.surfaceHigh)),
);

/// 열 [from]부터 [to] 전까지 한 줄. [rowIndex]가 null이면 머리글.
Widget _row(
  AskTable table,
  List<double> widths, {
  required int from,
  required int to,
  int? rowIndex,
}) {
  final last = table.columns.length - 1;
  return DecoratedBox(
    decoration: _rowDivider,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = from; i < to; i++)
          _Cell(
            text: rowIndex == null
                ? table.columns[i].label
                : table.rows[rowIndex][i],
            width: widths[i],
            isNumber: table.columns[i].isNumber,
            isHeader: rowIndex == null,
            gapAfter: i < last,
          ),
      ],
    ),
  );
}

/// 한 줄을 "열 이름 값"으로 읽게 하고, 화면의 칸은 읽지 않는다.
Widget _readable(AskTable table, int? rowIndex, Widget child) {
  if (rowIndex == null) return ExcludeSemantics(child: child);
  return Semantics(
    container: true,
    label: table.rowSemantics(rowIndex),
    excludeSemantics: true,
    child: child,
  );
}

class _FittedTable extends StatelessWidget {
  const _FittedTable({required this.table, required this.widths});

  final AskTable table;
  final List<double> widths;

  @override
  Widget build(BuildContext context) {
    final count = table.columns.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rowIndex in <int?>[
          null,
          ...table.rows.indexed.map((e) => e.$1),
        ])
          _readable(
            table,
            rowIndex,
            _row(table, widths, from: 0, to: count, rowIndex: rowIndex),
          ),
      ],
    );
  }
}

class _ScrollingTable extends StatefulWidget {
  const _ScrollingTable({
    required this.table,
    required this.widths,
    required this.maxWidth,
  });

  final AskTable table;
  final List<double> widths;
  final double maxWidth;

  @override
  State<_ScrollingTable> createState() => _ScrollingTableState();
}

class _ScrollingTableState extends State<_ScrollingTable> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final frozen = table.frozenColumnCount;
    final widths = [...widget.widths];
    // 고정 열이 카드 폭의 절반을 넘지 않게 줄인다(넘치는 이름은 말줄임표).
    final frozenWidth = widths.take(frozen).fold<double>(0, (s, w) => s + w);
    final frozenLimit = widget.maxWidth * 0.5;
    if (frozenWidth > frozenLimit) {
      for (var i = 0; i < frozen; i++) {
        widths[i] = widths[i] * frozenLimit / frozenWidth;
      }
    }
    final count = table.columns.length;
    final rowIndexes = <int?>[
      null,
      for (var i = 0; i < table.rows.length; i++) i,
    ];
    final boundaries = <double>[0];
    for (var i = frozen; i < count; i++) {
      boundaries.add(boundaries.last + widths[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (frozen > 0)
              Column(
                children: [
                  for (final rowIndex in rowIndexes)
                    _readable(
                      table,
                      rowIndex,
                      _row(
                        table,
                        widths,
                        from: 0,
                        to: frozen,
                        rowIndex: rowIndex,
                      ),
                    ),
                ],
              ),
            Expanded(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, child) => ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => _fade(bounds),
                  child: child,
                ),
                child: SingleChildScrollView(
                  controller: _controller,
                  scrollDirection: Axis.horizontal,
                  physics: _ColumnSnapPhysics(boundaries: boundaries),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final rowIndex in rowIndexes)
                        frozen > 0
                            ? ExcludeSemantics(
                                child: _row(
                                  table,
                                  widths,
                                  from: frozen,
                                  to: count,
                                  rowIndex: rowIndex,
                                ),
                              )
                            : _readable(
                                table,
                                rowIndex,
                                _row(
                                  table,
                                  widths,
                                  from: 0,
                                  to: count,
                                  rowIndex: rowIndex,
                                ),
                              ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const ExcludeSemantics(
          child: Row(
            children: [
              Icon(
                Icons.swipe_left_outlined,
                size: 14,
                color: AppColors.textMuted,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  AskEvidenceTable.scrollHint,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 더 밀 수 있는 쪽 끝을 흐리게: 오른쪽 28, 민 뒤에는 왼쪽 14.
  Shader _fade(Rect bounds) {
    final hasClients = _controller.hasClients;
    final offset = hasClients ? _controller.offset : 0.0;
    final max = hasClients ? _controller.position.maxScrollExtent : 1.0;
    final width = bounds.width <= 0 ? 1.0 : bounds.width;
    final left = offset > 0.5 ? 14 / width : 0.0;
    final right = offset < max - 0.5 ? 28 / width : 0.0;
    return LinearGradient(
      // 마스크라 색은 보이지 않고 불투명도만 쓴다.
      colors: const [
        Colors.transparent,
        Colors.black,
        Colors.black,
        Colors.transparent,
      ],
      stops: [0, left, 1 - right, 1],
    ).createShader(bounds);
  }
}

/// 가로로 민 뒤 가장 가까운 열 경계에서 멈춘다.
class _ColumnSnapPhysics extends ScrollPhysics {
  const _ColumnSnapPhysics({required this.boundaries, super.parent});

  final List<double> boundaries;

  @override
  _ColumnSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _ColumnSnapPhysics(boundaries: boundaries, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final projected = position.pixels + velocity * 0.25;
    final candidates = [
      for (final b in boundaries)
        if (b < position.maxScrollExtent) b,
      position.maxScrollExtent,
    ];
    var target = candidates.first;
    for (final b in candidates) {
      if ((b - projected).abs() < (target - projected).abs()) target = b;
    }
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 0.5 && velocity.abs() < 1) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
