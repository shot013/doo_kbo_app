import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_summary.dart';

/// 나의 직관 화면들의 카드 (surface, 모서리 16, 옅은 테두리).
class AttendanceCard extends StatelessWidget {
  const AttendanceCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final borderColor = this.borderColor;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: borderColor == null
            ? Border.all(color: AppColors.line)
            : Border.all(color: borderColor, width: 1.5),
      ),
      child: child,
    );
  }
}

/// `홈 로고 홈 점수:점수 원정 원정 로고`
class AttendanceMatchup extends StatelessWidget {
  const AttendanceMatchup({
    required this.homeTeamCode,
    required this.awayTeamCode,
    required this.text,
    this.fontSize = 15,
    super.key,
  });

  final String homeTeamCode;
  final String awayTeamCode;
  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TeamLogo(teamCode: homeTeamCode, size: 22),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        TeamLogo(teamCode: awayTeamCode, size: 22),
      ],
    );
  }
}

/// 목록 행 오른쪽 배지. 승·패·무는 원형, 경기 전·경기 중·취소·연기는 글자.
class AttendanceBadgeView extends StatelessWidget {
  const AttendanceBadgeView(this.badge, {super.key});

  final AttendanceBadge badge;

  @override
  Widget build(BuildContext context) {
    if (!badge.isResult) {
      return Text(
        badge.label,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      );
    }
    final color = badge == AttendanceBadge.win
        ? AppColors.accent
        : AppColors.textMuted;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        badge.label,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 나의 직관 목록 행: `MM.DD 요일 | 매치업, 구장 | 배지`.
class AttendanceRow extends StatelessWidget {
  const AttendanceRow({
    required this.record,
    required this.badge,
    required this.onTap,
    super.key,
  });

  final AttendanceRecord record;
  final AttendanceBadge? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Column(
                children: [
                  Text(
                    record.monthDayText,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.weekdayText,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AttendanceMatchup(
                    homeTeamCode: record.homeTeamCode,
                    awayTeamCode: record.awayTeamCode,
                    text: record.matchupText,
                    fontSize: 14,
                  ),
                  if (record.stadium case final stadium?) ...[
                    const SizedBox(height: 4),
                    Text(
                      stadium,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              AttendanceBadgeView(badge),
            ],
          ],
        ),
      ),
    );
  }
}

/// 직관 요약 세 칸: 직관 수, 직관 승률, 다녀온 구장 (정책서 5.10).
/// 나의 직관 탭과 비시즌 홈 카드가 함께 쓴다.
class AttendanceSummaryCells extends StatelessWidget {
  const AttendanceSummaryCells({
    required this.summary,
    this.showStadiumNames = true,
    this.cellColor = AppColors.surface,
    super.key,
  });

  final AttendanceSummary summary;

  /// 칸 배경. 카드 안에 놓을 때는 [AppColors.surfaceHigh].
  final Color cellColor;

  /// 구장 칸 아랫줄에 구장 이름을 보일지.
  final bool showStadiumNames;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SummaryCell(
              color: cellColor,
              value: summary.countText,
              label: '직관',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCell(
              color: cellColor,
              value: summary.winRateText,
              valueColor: summary.hasWinRate
                  ? AppColors.accent
                  : AppColors.textMuted,
              label: '직관 승률',
              caption: summary.winRateCaption,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCell(
              color: cellColor,
              value: summary.stadiumCountText,
              label: '다녀온 구장',
              caption: showStadiumNames ? summary.stadiumCaption : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.color,
    required this.value,
    required this.label,
    this.valueColor = AppColors.textPrimary,
    this.caption,
  });

  final Color color;
  final String value;
  final String label;
  final Color valueColor;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final caption = this.caption;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          if (caption != null && caption.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              caption,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
