import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/recent_form_badge.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_summary.dart';

/// `원정 로고 원정 점수:점수 홈 홈 로고` (원정·홈 순서, KAN-179).
class AttendanceMatchup extends StatelessWidget {
  const AttendanceMatchup({
    required this.homeTeamCode,
    required this.awayTeamCode,
    required this.text,
    this.fontSize = 15,
    this.color = AppColors.textPrimary,
    super.key,
  });

  final String homeTeamCode;
  final String awayTeamCode;
  final String text;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // 글자 크게에서는 팀 이름과 점수가 잘리지 않게 로고를 뺀다.
    final showLogos = !isLargeText(context);
    return Row(
      children: [
        if (showLogos) ...[
          TeamLogo(teamCode: awayTeamCode, size: 20),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (showLogos) ...[
          const SizedBox(width: 6),
          TeamLogo(teamCode: homeTeamCode, size: 20),
        ],
      ],
    );
  }
}

/// 목록 줄 오른쪽 배지. 승·패·무는 최근 경기 칸과 같은 사각 칸, 경기 전·경기
/// 중·취소·연기는 글자.
class AttendanceBadgeView extends StatelessWidget {
  const AttendanceBadgeView(this.badge, {super.key});

  final AttendanceBadge badge;

  @override
  Widget build(BuildContext context) {
    final code = badge.resultCode;
    if (code == null) {
      return Text(
        badge.label,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      );
    }
    return RecentFormBadge(result: code);
  }
}

/// 나의 직관 목록 줄: `MM.DD 요일 | 매치업, 구장 | 배지` (예상도 myAttendance).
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            SizedBox(
              width: isLargeText(context) ? 66 : 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.monthDayText,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppText.tabular,
                    ),
                  ),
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
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AttendanceMatchup(
                    homeTeamCode: record.homeTeamCode,
                    awayTeamCode: record.awayTeamCode,
                    text: record.matchupText,
                  ),
                  if (record.stadium case final stadium?)
                    Text(
                      stadium,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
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

/// 나의 직관 위쪽 면 요약: `직관 승률 · 5승 3패` 아래 큰 승률, 오른쪽에
/// `8경기 다녀왔어요`와 `구장 3곳 · 잠실, 문학, 수원` (예상도 myAttendance).
class AttendanceHeroSummary extends StatelessWidget {
  const AttendanceHeroSummary({required this.summary, super.key});

  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final stadiumLine = summary.heroStadiumLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(summary.heroCaption, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 2),
        Row(
          children: [
            Text(
              summary.winRateText,
              textScaler: TextScaler.noScaling,
              style: AppText.bigNumber.copyWith(
                color: HeroColors.of(context).onHero,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: summary.countText,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const TextSpan(text: ' 다녀왔어요'),
                      ],
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (stadiumLine != null)
                    Text(stadiumLine, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
