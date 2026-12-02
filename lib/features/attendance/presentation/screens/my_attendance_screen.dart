import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';
import '../../domain/entities/attendance_list.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_source.dart';
import '../providers/attendance_providers.dart';
import '../widgets/attendance_snack_bar.dart';
import '../widgets/attendance_widgets.dart';
import 'add_attendance_screen.dart';

/// 나의 직관 탭 (정책서 5.9, 5.10). 기기에 저장한 직관 기록을 시즌별로 보이고,
/// 맨 위에 고른 시즌의 요약 세 칸(직관 수, 직관 승률, 다녀온 구장)을 둔다.
///
/// 하단 탭의 두 번째 자리라 앱바와 좌우 여백은 [MainShell]이 그린다.
class MyAttendanceScreen extends ConsumerStatefulWidget {
  const MyAttendanceScreen({super.key});

  static const routeName = 'myAttendance';
  static const routePath = '/my-attendance';

  @override
  ConsumerState<MyAttendanceScreen> createState() => _MyAttendanceScreenState();
}

class _MyAttendanceScreenState extends ConsumerState<MyAttendanceScreen> {
  @override
  void initState() {
    super.initState();
    // 끝나지 않았던 경기만 다시 받아 점수·상태를 갱신한다.
    unawaited(ref.read(attendanceRecordsProvider.notifier).refreshUnfinished());
  }

  void _openAddScreen() => context.pushNamed(AddAttendanceScreen.routeName);

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(attendanceRecordsProvider);
    final selectedYear = ref.watch(selectedAttendanceSeasonProvider);
    final year =
        selectedYear ?? list.defaultSeasonYear(ref.read(clockProvider)().year);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(
          year: year,
          years: [for (final season in list.seasons) season.year],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          _EmptyState(onAdd: _openAddScreen)
        else
          _SeasonView(season: list.seasonOf(year), onAdd: _openAddScreen),
        const SizedBox(height: 20),
        const Text(
          '기록은 이 휴대폰에만 저장돼요. 앱을 지우면 함께 지워져요.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const BottomNavSpacer(),
      ],
    );
  }
}

/// `나의 직관` 제목과 시즌 고르기. 기록이 있는 시즌이 없으면 고르기를 숨긴다.
class _Header extends ConsumerWidget {
  const _Header({required this.year, required this.years});

  final int year;
  final List<int> years;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            '나의 직관',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (years.isNotEmpty)
          PopupMenuButton<int>(
            initialValue: year,
            color: AppColors.surfaceHigh,
            onSelected: ref
                .read(selectedAttendanceSeasonProvider.notifier)
                .select,
            itemBuilder: (context) => [
              for (final option in years)
                PopupMenuItem(
                  value: option,
                  child: Text(
                    '$option 시즌',
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$year 시즌',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.textPrimary,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SeasonView extends ConsumerWidget {
  const _SeasonView({required this.season, required this.onAdd});

  final AttendanceSeason season;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceSummaryCells(summary: season.summaryFor(favoriteTeamCode)),
        const SizedBox(height: 24),
        Row(
          children: [
            const Text(
              '직관한 경기',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${season.records.length}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                '경기 추가',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (season.records.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              '이 시즌에는 직관 기록이 없어요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
        for (final record in season.records) ...[
          AttendanceCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _DismissibleRow(
                record: record,
                badge: record.badgeFor(favoriteTeamCode),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DismissibleRow extends ConsumerWidget {
  const _DismissibleRow({required this.record, required this.badge});

  final AttendanceRecord record;
  final AttendanceBadge? badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(attendanceRecordsProvider.notifier);
    return Dismissible(
      key: ValueKey('attendance-${record.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.surfaceHigh,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: AppColors.textMuted),
      ),
      onDismissed: (_) {
        // 해제하면 이 줄이 목록에서 빠지므로, 저장을 기다리지 않고 아직 화면에
        // 붙어 있을 때 스낵바를 띄운다.
        unawaited(notifier.uncheck(record.gameId, AttendanceSource.list));
        showAttendanceSnackBar(
          context,
          message: attendanceRemovedMessage,
          actionLabel: '되돌리기',
          onAction: () => notifier.check(record.game, AttendanceSource.list),
        );
      },
      child: AttendanceRow(
        record: record,
        badge: badge,
        onTap: () => context.pushNamed(
          GameSummaryScreen.routeName,
          queryParameters: {'date': record.gameDate, 'gameId': record.gameId},
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.surfaceHigh,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.stadium_outlined,
                color: AppColors.textMuted,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '아직 직관 기록이 없어요',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '다녀온 경기를 추가하면 여기에 쌓여요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                '경기 추가',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
