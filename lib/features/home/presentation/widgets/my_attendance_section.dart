import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../attendance/domain/entities/attendance_summary.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../attendance/presentation/screens/my_attendance_screen.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../providers/home_card_providers.dart';

/// 홈의 나의 직관 줄 (정책서 5.9, KAN-179 예상도 full/01). 직관 수·승패·승률과
/// 마지막 직관을 보이고, 누르면 나의 직관 탭으로 간다.
class MyAttendanceSection extends ConsumerWidget {
  const MyAttendanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(attendanceRecordsProvider);
    final myTeam = ref.watch(favoriteTeamCodeProvider).value;
    final last = list.last;
    void open() {
      trackHomeCardTap(ref, 'attendance');
      context.goNamed(MyAttendanceScreen.routeName);
    }

    return Column(
      children: [
        SectionHeader(title: '나의 직관', trailing: '전체 보기', onTrailingTap: open),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AttendanceSummaryRow(
            title: last == null
                ? '직관 ${list.countText}'
                : AttendanceSummary.of(
                    list.records,
                    favoriteTeamCode: myTeam,
                  ).homeLine,
            subtitle: last == null
                ? '다녀온 경기를 기록해 보세요'
                : last.lastAttendanceText,
            onTap: open,
          ),
        ),
      ],
    );
  }
}

/// 흰 카드 한 줄: 굵은 제목, 보조 한 줄, 오른쪽 화살표. 홈 시즌·비시즌이 같이 쓴다.
class AttendanceSummaryRow extends StatelessWidget {
  const AttendanceSummaryRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.chevron_right_rounded,
            size: 24,
            color: AppColors.textFaint,
          ),
        ],
      ),
    );
  }
}
