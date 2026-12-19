import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/player_monthly_chart.dart';

/// 선수 상세 월별 타율·평균자책 그래프(KAN-177). 치수와 문구는 확정 예상도
/// `player-monthly-chart-workflow/design/04-spec.png`를 따른다. 차트 라이브러리 없이 직접 그린다.
class MonthlyStatSection extends StatelessWidget {
  const MonthlyStatSection({required this.chart, super.key});

  final PlayerMonthlyChart chart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              chart.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: Text(
                chart.seasonLabel,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _MonthlyChartCard(chart: chart),
      ],
    );
  }
}

class _MonthlyChartCard extends StatefulWidget {
  const _MonthlyChartCard({required this.chart});

  final PlayerMonthlyChart chart;

  @override
  State<_MonthlyChartCard> createState() => _MonthlyChartCardState();
}

/// 누른 달 하나만 기억하는 화면 안 상태라 Riverpod에 올리지 않는다.
class _MonthlyChartCardState extends State<_MonthlyChartCard> {
  int? _selected;

  void _toggle(int index) =>
      setState(() => _selected = _selected == index ? null : index);

  @override
  Widget build(BuildContext context) {
    final chart = widget.chart;
    final legend = chart.seasonLegend;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (legend != null || chart.isPitching) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 4,
                children: [
                  if (legend != null) _SeasonLegend(text: legend),
                  if (chart.isPitching) const _LowerIsBetter(),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          _ChartArea(chart: chart, selected: _selected, onTap: _toggle),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _SelectedMonthBar(chart: chart, selected: _selected),
          ),
          for (final note in chart.notes)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: _NoteRow(note: note),
            ),
        ],
      ),
    );
  }
}

class _SeasonLegend extends StatelessWidget {
  const _SeasonLegend({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: const Size(20, 8), painter: _LegendDashPainter()),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _LowerIsBetter extends StatelessWidget {
  const _LowerIsBetter();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.arrow_downward, size: 14, color: AppColors.textPrimary),
        SizedBox(width: 2),
        Text(
          '낮을수록 좋아요',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SelectedMonthBar extends StatelessWidget {
  const _SelectedMonthBar({required this.chart, required this.selected});

  final PlayerMonthlyChart chart;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final index = selected;
    const strong = TextStyle(
      color: AppColors.textPrimary,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    );
    const muted = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: index == null
          ? const Row(
              children: [
                Icon(
                  Icons.touch_app_outlined,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                SizedBox(width: 6),
                Expanded(child: Text('점을 누르면 그 달의 기록을 볼 수 있어요', style: muted)),
              ],
            )
          : SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 2,
                children: [
                  Text.rich(
                    TextSpan(
                      text: chart.selectedMonth(index),
                      children: [
                        if (chart.selectedValue(index) case final value?)
                          TextSpan(text: '  $value'),
                      ],
                    ),
                    style: strong,
                  ),
                  Text(chart.selectedDetail(index), style: muted),
                ],
              ),
            ),
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note});

  final MonthlyChartNote note;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: CustomPaint(
            size: const Size(10, 10),
            painter: _NoteShapePainter(note.shape),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            note.text,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

/// 그래프와 달 이름. 칸 하나 전체(그래프 + 달 이름)를 누를 수 있다.
class _ChartArea extends StatelessWidget {
  const _ChartArea({
    required this.chart,
    required this.selected,
    required this.onTap,
  });

  final PlayerMonthlyChart chart;
  final int? selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    // 그래프 안 글자(값, 달 이름)는 칸 폭이 정해져 있어 1.3배에서 멈춘다(기록 표, 앱바와 같은 방식).
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: _ChartMetrics.maxTextScale);
    final metrics = _ChartMetrics(scaler.scale(12) / 12);
    return SizedBox(
      height: metrics.totalHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _MonthlyChartPainter(
                  chart: chart,
                  selected: selected,
                  metrics: metrics,
                  textScaler: scaler,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                for (var i = 0; i < chart.points.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected == i,
                      label: chart.semanticsLabel(i),
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 그래프 세로 치수. 값 띠 96에 위아래로 값 글자 자리를 두고(글자 1배에서 26),
/// 아래에 달 이름 줄을 둔다. 1배에서 그래프 148 + 달 이름 18 = 누르는 높이 166.
class _ChartMetrics {
  _ChartMetrics(this.textScale);

  static const maxTextScale = 1.3;
  static const band = 96.0;
  static const labelGap = 11.0;

  final double textScale;

  /// 값 글자가 차지하는 높이(점에서 띄운 거리 포함).
  double get labelHeight => labelGap + 15 * textScale;

  double get pad => labelHeight;
  double get bandTop => pad;
  double get bandBottom => pad + band;
  double get chartHeight => band + pad * 2;
  double get monthHeight => 18 * textScale;
  double get totalHeight => chartHeight + monthHeight;

  double yOf(double position) => bandBottom - position * band;
}

class _MonthlyChartPainter extends CustomPainter {
  _MonthlyChartPainter({
    required this.chart,
    required this.selected,
    required this.metrics,
    required this.textScaler,
  });

  final PlayerMonthlyChart chart;
  final int? selected;
  final _ChartMetrics metrics;
  final TextScaler textScaler;

  static const _dotRadius = 6.0;
  static const _hollowRadius = 4.5;
  static const _triangleWidth = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final points = chart.points;
    final columnWidth = size.width / points.length;
    double xOf(int index) => columnWidth * (index + 0.5);

    _paintSeasonLine(canvas, size);

    final index = selected;
    if (index != null) _paintSelectedRule(canvas, xOf(index), index);

    for (var i = 0; i + 1 < points.length; i++) {
      if (!chart.connectsToNext(i)) continue;
      final from = Offset(xOf(i), _yOf(points[i]));
      final to = Offset(xOf(i + 1), _yOf(points[i + 1]));
      if (chart.dottedToNext(i)) {
        _paintDotted(canvas, from, to);
      } else {
        canvas.drawLine(
          from,
          to,
          Paint()
            ..color = AppColors.accent
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final x = xOf(i);
      if (point.hasValue) {
        _paintMark(canvas, Offset(x, _yOf(point)), point, selected == i);
        _paintValue(canvas, size, x, point);
      } else if (point.state != MonthlyChartState.upcoming) {
        _paintText(
          canvas,
          '–',
          const TextStyle(color: AppColors.textMuted, fontSize: 12),
          center: Offset(x, metrics.chartHeight - 9 * metrics.textScale),
        );
      }
      _paintMonth(canvas, columnWidth, x, point, selected == i);
    }
  }

  double _yOf(MonthlyChartPoint point) => metrics.yOf(point.position!);

  void _paintSeasonLine(Canvas canvas, Size size) {
    final position = chart.seasonPosition;
    if (position == null) return;
    final y = metrics.yOf(position);
    final paint = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1;
    for (var x = 4.0; x < size.width - 4; x += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 4).clamp(0, size.width - 4), y),
        paint,
      );
    }
  }

  /// 누른 달의 세로 줄. 점(또는 값 글자)에서 달 이름 위까지만 긋는다.
  void _paintSelectedRule(Canvas canvas, double x, int index) {
    final point = chart.points[index];
    double top;
    if (point.hasValue) {
      top = _yOf(point) + _dotRadius + 3;
      if (!point.labelAbove) top += metrics.labelHeight + 2;
    } else {
      top = metrics.bandBottom - 6;
    }
    final bottom = metrics.chartHeight;
    if (bottom <= top) return;
    canvas.drawLine(
      Offset(x, top),
      Offset(x, bottom),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1,
    );
  }

  void _paintDotted(Canvas canvas, Offset from, Offset to) {
    final paint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.75)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final delta = to - from;
    final length = delta.distance;
    if (length == 0) return;
    final unit = delta / length;
    // 1 긋고 5 띄움.
    for (var d = 0.0; d < length; d += 6) {
      final end = d + 1 > length ? length : d + 1;
      canvas.drawLine(from + unit * d, from + unit * end, paint);
    }
  }

  void _paintMark(
    Canvas canvas,
    Offset center,
    MonthlyChartPoint point,
    bool isSelected,
  ) {
    if (isSelected) {
      canvas.drawCircle(center, 12, Paint()..color = AppColors.accentSoft);
    }
    final fill = Paint()..color = AppColors.accent;
    final surface = Paint()..color = AppColors.surface;
    final ring = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    if (point.overflow) {
      final half = (isSelected ? _triangleWidth + 2 : _triangleWidth) / 2;
      final path = Path()
        ..moveTo(center.dx, center.dy - half)
        ..lineTo(center.dx + half, center.dy + half * 0.8)
        ..lineTo(center.dx - half, center.dy + half * 0.8)
        ..close();
      if (point.hollow) {
        canvas
          ..drawPath(path, surface)
          ..drawPath(path, ring);
      } else {
        canvas.drawPath(path, fill);
      }
      return;
    }

    if (point.hollow) {
      final radius = isSelected ? _hollowRadius + 1 : _hollowRadius;
      canvas
        ..drawCircle(center, radius, surface)
        ..drawCircle(center, radius, ring);
      return;
    }

    final radius = isSelected ? 7.0 : _dotRadius;
    canvas
      ..drawCircle(center, radius + 2, surface)
      ..drawCircle(center, radius, fill);
  }

  void _paintValue(
    Canvas canvas,
    Size size,
    double x,
    MonthlyChartPoint point,
  ) {
    final text = point.stat.valueText;
    if (text == null) return;
    final style = TextStyle(
      color: point.hollow ? AppColors.textMuted : AppColors.textPrimary,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final painter = _layout(text, style);
    final y = _yOf(point);
    final top = point.labelAbove
        ? y - _ChartMetrics.labelGap - painter.height
        : y + _ChartMetrics.labelGap;
    final left = (x - painter.width / 2).clamp(0.0, size.width - painter.width);
    // 점선 위에서도 읽히도록 카드 바탕색 테두리를 먼저 그린다.
    _layout(
      text,
      TextStyle(
        fontSize: style.fontSize,
        fontWeight: style.fontWeight,
        fontFeatures: style.fontFeatures,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.surface,
      ),
    ).paint(canvas, Offset(left, top));
    painter.paint(canvas, Offset(left, top));
  }

  void _paintMonth(
    Canvas canvas,
    double columnWidth,
    double x,
    MonthlyChartPoint point,
    bool isSelected,
  ) {
    var color = isSelected ? AppColors.textPrimary : AppColors.textMuted;
    if (point.state == MonthlyChartState.upcoming) {
      color = color.withValues(alpha: 0.45);
    }
    var style = TextStyle(
      color: color,
      fontSize: 12,
      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
    );
    var painter = _layout(point.stat.label, style);
    // 그래도 달 이름이 칸보다 넓으면 그 글자만 칸에 맞게 줄인다.
    if (painter.width > columnWidth - 2) {
      style = style.copyWith(fontSize: 12 * (columnWidth - 2) / painter.width);
      painter = _layout(point.stat.label, style);
    }
    painter.paint(
      canvas,
      Offset(
        x - painter.width / 2,
        metrics.chartHeight + (metrics.monthHeight - painter.height) / 2,
      ),
    );
  }

  void _paintText(
    Canvas canvas,
    String text,
    TextStyle style, {
    required Offset center,
  }) {
    final painter = _layout(text, style);
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(
      text: text,
      style: style.copyWith(fontFamily: AppTheme.fontFamily),
    ),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();

  @override
  bool shouldRepaint(_MonthlyChartPainter oldDelegate) =>
      oldDelegate.chart != chart ||
      oldDelegate.selected != selected ||
      oldDelegate.metrics.textScale != metrics.textScale;
}

class _LegendDashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), paint);
    }
  }

  @override
  bool shouldRepaint(_LegendDashPainter oldDelegate) => false;
}

class _NoteShapePainter extends CustomPainter {
  _NoteShapePainter(this.shape);

  final MonthlyChartNoteShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final center = size.center(Offset.zero);
    switch (shape) {
      case MonthlyChartNoteShape.hollowDot:
        canvas.drawCircle(center, 3.5, ring);
      case MonthlyChartNoteShape.triangle:
      case MonthlyChartNoteShape.hollowTriangle:
        final path = Path()
          ..moveTo(center.dx, 1)
          ..lineTo(size.width - 1, size.height - 1)
          ..lineTo(1, size.height - 1)
          ..close();
        canvas.drawPath(
          path,
          shape == MonthlyChartNoteShape.triangle
              ? (Paint()..color = AppColors.accent)
              : ring,
        );
    }
  }

  @override
  bool shouldRepaint(_NoteShapePainter oldDelegate) =>
      oldDelegate.shape != shape;
}
