import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/player_monthly_chart.dart';

/// 선수 상세 월별 타율·평균자책 그래프 카드 (KAN-177, KAN-179 예상도 full/07).
/// 흰 카드 안에 제목, 그래프, 고른 달 줄, 범례. 처음 열면 가장 최근 달이 골라져
/// 있고(A5) 다른 달을 누르면 그 달로 바뀐다. 색은 그 팀 색(HeroColors).
/// 차트 라이브러리 없이 직접 그린다.
class MonthlyStatSection extends StatefulWidget {
  const MonthlyStatSection({required this.chart, super.key});

  final PlayerMonthlyChart chart;

  @override
  State<MonthlyStatSection> createState() => _MonthlyStatSectionState();
}

/// 고른 달 하나만 기억하는 화면 안 상태라 Riverpod에 올리지 않는다(KAN-177).
class _MonthlyStatSectionState extends State<MonthlyStatSection> {
  late int _selected = widget.chart.initialSelection;

  @override
  void didUpdateWidget(MonthlyStatSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chart != widget.chart) {
      _selected = widget.chart.initialSelection;
    }
  }

  void _select(int index) => setState(() => _selected = index);

  @override
  Widget build(BuildContext context) {
    final chart = widget.chart;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 글자를 크게 하면 설명이 제목 아래 줄로 내려간다.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                chart.title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                chart.headerNote,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ChartArea(chart: chart, selected: _selected, onTap: _select),
          const SizedBox(height: 10),
          _SelectedMonthBar(chart: chart, selected: _selected),
          if (chart.legend.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  for (final item in chart.legend) _LegendItem(item: item),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// `9~10월  80타수 23안타` 줄. 옅은 팀 색 바탕.
class _SelectedMonthBar extends StatelessWidget {
  const _SelectedMonthBar({required this.chart, required this.selected});

  final PlayerMonthlyChart chart;
  final int selected;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: hero.soft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: chart.selectedMonth(selected),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: '  ${chart.selectedDetail(selected)}'),
          ],
        ),
        style: TextStyle(color: hero.onSoft, fontSize: 13),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.item});

  final MonthlyChartLegend item;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size(
            item.mark == MonthlyChartLegendMark.seasonLine ? 16 : 11,
            11,
          ),
          painter: _LegendMarkPainter(
            item.mark,
            accent: HeroColors.of(context).accent,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          item.text,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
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
  final int selected;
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
                  accent: HeroColors.of(context).accent,
                  soft: HeroColors.of(context).soft,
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
    required this.accent,
    required this.soft,
  });

  final PlayerMonthlyChart chart;
  final int selected;
  final _ChartMetrics metrics;
  final TextScaler textScaler;
  final Color accent;
  final Color soft;

  static const _dotRadius = 5.0;
  static const _hollowRadius = 4.5;
  static const _triangleWidth = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final points = chart.points;
    final columnWidth = size.width / points.length;
    double xOf(int index) => columnWidth * (index + 0.5);

    // 고른 달 칸: 옅은 팀 색 둥근 띠(달 이름 위까지).
    final band = Rect.fromCenter(
      center: Offset(xOf(selected), metrics.chartHeight / 2),
      width: (columnWidth - 4).clamp(0.0, 44.0),
      height: metrics.chartHeight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(band, const Radius.circular(12)),
      Paint()..color = soft,
    );

    _paintSeasonLine(canvas, size);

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
            ..color = accent
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final x = xOf(i);
      if (point.hasValue) {
        _paintMark(canvas, Offset(x, _yOf(point)), point, selected == i);
        _paintValue(canvas, size, x, point, selected == i);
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
      ..color = AppColors.textFaint
      ..strokeWidth = 1.5;
    for (var x = 4.0; x < size.width - 4; x += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 4).clamp(0, size.width - 4), y),
        paint,
      );
    }
  }

  void _paintDotted(Canvas canvas, Offset from, Offset to) {
    final paint = Paint()
      ..color = accent.withValues(alpha: 0.75)
      ..strokeWidth = 2.5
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
    final fill = Paint()..color = accent;
    final surface = Paint()..color = AppColors.surface;
    final ring = Paint()
      ..color = accent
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

    final radius = isSelected ? 6.5 : _dotRadius;
    canvas
      ..drawCircle(center, radius + 2, surface)
      ..drawCircle(center, radius + 1.25, fill);
  }

  void _paintValue(
    Canvas canvas,
    Size size,
    double x,
    MonthlyChartPoint point,
    bool isSelected,
  ) {
    final text = point.stat.valueLabel;
    if (text == null) return;
    final style = TextStyle(
      color: point.hollow ? AppColors.textMuted : AppColors.textPrimary,
      fontSize: 12,
      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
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
          ..color = isSelected ? soft : AppColors.surface,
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
      oldDelegate.metrics.textScale != metrics.textScale ||
      oldDelegate.accent != accent ||
      oldDelegate.soft != soft;
}

class _LegendMarkPainter extends CustomPainter {
  _LegendMarkPainter(this.mark, {required this.accent});

  final MonthlyChartLegendMark mark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    switch (mark) {
      case MonthlyChartLegendMark.seasonLine:
        final paint = Paint()
          ..color = AppColors.textFaint
          ..strokeWidth = 1.5;
        for (var x = 0.0; x < size.width; x += 8) {
          canvas.drawLine(
            Offset(x, center.dy),
            Offset((x + 4).clamp(0, size.width), center.dy),
            paint,
          );
        }
      case MonthlyChartLegendMark.hollowDot:
        canvas.drawCircle(
          center,
          4,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case MonthlyChartLegendMark.triangle:
        final path = Path()
          ..moveTo(center.dx, 1)
          ..lineTo(size.width - 1, size.height - 1)
          ..lineTo(1, size.height - 1)
          ..close();
        canvas.drawPath(path, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_LegendMarkPainter oldDelegate) =>
      oldDelegate.mark != mark || oldDelegate.accent != accent;
}
