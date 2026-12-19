import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_source.dart';
import '../providers/attendance_providers.dart';
import '../widgets/attendance_snack_bar.dart';
import '../widgets/attendance_widgets.dart';
import 'add_attendance_screen.dart';

/// 나의 직관 탭 (정책서 5.9, 5.10, KAN-179 예상도 full/03). 위쪽 면에 제목과 시즌
/// 고르기, 고른 시즌의 직관 승률(크게)·경기 수·구장. 아래는 날짜 순 목록 카드.
///
/// 하단 탭의 두 번째 자리라 앱바는 [MainShell]이 그린다.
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
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final year =
        selectedYear ?? list.defaultSeasonYear(ref.read(clockProvider)().year);
    final season = list.isEmpty ? null : list.seasonOf(year);
    final years = [for (final season in list.seasons) season.year];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HeroPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('나의 직관', style: AppText.screenTitle),
                  ),
                  _SeasonPicker(
                    year: year,
                    years: years.isEmpty ? [year] : years,
                  ),
                ],
              ),
              if (season != null && season.records.isNotEmpty) ...[
                const SizedBox(height: 12),
                AttendanceHeroSummary(
                  summary: season.summaryFor(favoriteTeamCode),
                ),
              ],
            ],
          ),
        ),
        if (season == null) ...[
          const SizedBox(height: 16),
          _EmptyCard(onAdd: _openAddScreen),
        ] else ...[
          SectionHeader(
            title: '직관한 경기',
            count: '${season.records.length}',
            trailing: '경기 추가',
            trailingIcon: Icons.add_rounded,
            onTrailingTap: _openAddScreen,
          ),
          if (season.records.isEmpty)
            const EmptyStateCard(title: '이 시즌에는 직관 기록이 없어요')
          else
            AppListCard(
              children: [
                for (final record in season.records)
                  _DismissibleRow(
                    record: record,
                    badge: record.badgeFor(favoriteTeamCode),
                  ),
              ],
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              '기록은 이 휴대폰에만 저장돼요. 앱을 지우면 함께 지워져요.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
        const BottomNavSpacer(),
      ],
    );
  }
}

/// 위쪽 면 오른쪽 `2026 시즌 ⌄`. 기록이 없으면 올해 하나만 있다.
class _SeasonPicker extends ConsumerWidget {
  const _SeasonPicker({required this.year, required this.years});

  final int year;
  final List<int> years;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<int>(
      initialValue: year,
      tooltip: '시즌 고르기',
      onSelected: ref.read(selectedAttendanceSeasonProvider.notifier).select,
      itemBuilder: (context) => [
        for (final option in years)
          PopupMenuItem(value: option, child: Text('$option 시즌')),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.only(left: 14, right: 10),
        decoration: BoxDecoration(
          color: HeroColors.of(context).glass,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$year 시즌',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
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
        color: AppColors.graySoft,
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

/// 기록이 하나도 없을 때 (예상도 myAttendance-1).
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          children: [
            const Text(
              '아직 직관 기록이 없어요',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '다녀온 경기를 추가하면 승률과 구장이 쌓여요',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  '경기 추가',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: hero.hero,
                  foregroundColor: hero.onHero,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
