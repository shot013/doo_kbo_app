import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../game/domain/entities/game.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_source.dart';
import '../providers/attendance_providers.dart';
import '../widgets/attendance_calendar_dialog.dart';
import '../widgets/attendance_widgets.dart';

/// 경기 추가 (정책서 5.9, KAN-179 예상도 addAttendance). 위쪽 면에서 날짜를 골라
/// 그날 경기를 눌러 추가·해제한다.
class AddAttendanceScreen extends ConsumerWidget {
  const AddAttendanceScreen({super.key});

  static const routeName = 'addAttendance';

  /// [MyAttendanceScreen.routePath] 아래 `add`.
  static const routePath = 'add';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = todayDate(ref);
    final picked = ref.watch(addAttendanceDateProvider);
    // 기본은 HOME 최근 경기 결과와 같은 최근 경기일, 없으면 오늘.
    final recentDate = ref.watch(
      recentGameResultsProvider.select(
        (results) => results.whenData(
          (games) => games.isEmpty ? null : games.first.gameDate,
        ),
      ),
    );

    final Widget body;
    if (picked == null && recentDate.isLoading) {
      body = const Padding(
        padding: EdgeInsets.only(top: 16),
        child: SkeletonCard(lines: 4),
      );
    } else {
      final date = picked ?? recentDate.value ?? today;
      body = _AddAttendanceBody(date: date, today: today);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('경기 추가')),
      body: body,
    );
  }
}

class _AddAttendanceBody extends ConsumerWidget {
  const _AddAttendanceBody({required this.date, required this.today});

  final String date;
  final String today;

  void _select(WidgetRef ref, String date) =>
      ref.read(addAttendanceDateProvider.notifier).select(date);

  String _shift(int days) {
    final parsed = DateTime.parse(date);
    return isoDate(DateTime(parsed.year, parsed.month, parsed.day + days));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamesAsync = ref.watch(gamesOnDateProvider(date));
    final canGoNext = date.compareTo(today) < 0;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        HeroPanel(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Row(
            children: [
              _GlassButton(
                tooltip: '이전 날',
                onTap: () => _select(ref, _shift(-1)),
                child: const Icon(Icons.chevron_left_rounded),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _GlassButton(
                  tooltip: '날짜 고르기',
                  onTap: () async {
                    final chosen = await showAttendanceCalendar(
                      context,
                      selected: date,
                      today: today,
                    );
                    if (chosen != null) _select(ref, chosen);
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          monthDayWithWeekday(date),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _GlassButton(
                tooltip: '다음 날',
                onTap: canGoNext ? () => _select(ref, _shift(1)) : null,
                child: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Text(
            '다녀온 경기를 눌러 추가하세요. 다시 누르면 빠져요.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
        ...gamesAsync.when(
          data: (games) => games.isEmpty
              ? [const EmptyStateCard(title: '이 날은 경기가 없어요')]
              : [
                  for (final game in games) ...[
                    _GameTile(game: game, today: today),
                    const SizedBox(height: 10),
                  ],
                ],
          loading: () => [const SkeletonCard(lines: 4)],
          error: (error, stackTrace) => [
            ErrorRetryCard(
              error: error,
              what: '경기',
              onRetry: () => ref.invalidate(gamesOnDateProvider(date)),
            ),
          ],
        ),
      ],
    );
  }
}

/// 위쪽 면 위 반투명 버튼 (높이 44, 모서리 14). [onTap]이 없으면 흐리게.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: hero.glass,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            width: child is Icon ? 44 : null,
            child: Opacity(
              opacity: enabled ? 1 : 0.4,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameTile extends ConsumerWidget {
  const _GameTile({required this.game, required this.today});

  final Game game;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = HeroColors.of(context);
    final attended = ref.watch(
      attendanceRecordsProvider.select((list) => list.contains(game.id)),
    );
    final allowed = canAttend(
      gameDate: game.gameDate,
      status: game.status,
      today: today,
    );
    final notifier = ref.read(attendanceRecordsProvider.notifier);
    final attendanceGame = AttendanceGame.fromGame(game);

    // 글자 크게에서는 `추가할 수 없음`을 매치업 아래 줄로 내린다.
    final large = isLargeText(context);
    const blockedText = Text(
      '추가할 수 없음',
      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
    );
    final Widget? trailing;
    if (attended) {
      trailing = Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: hero.hero, shape: BoxShape.circle),
        child: Icon(
          Icons.check_rounded,
          color: hero.onHero,
          size: 20,
          semanticLabel: '추가됨',
        ),
      );
    } else if (allowed) {
      trailing = Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.textFaint, width: 1.5),
        ),
        child: Semantics(label: '추가 안 됨'),
      );
    } else {
      trailing = large ? null : blockedText;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: AppCard.decoration.copyWith(
          border: attended ? Border.all(color: hero.hero, width: 2) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            // 이미 추가한 경기는 취소·연기됐어도 뺄 수 있게 둔다.
            onTap: attended
                ? () => notifier.uncheck(game.id, AttendanceSource.addScreen)
                : allowed
                ? () =>
                      notifier.check(attendanceGame, AttendanceSource.addScreen)
                : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attendanceGame.placeAndStatusText,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        AttendanceMatchup(
                          homeTeamCode: game.homeTeamCode,
                          awayTeamCode: game.awayTeamCode,
                          text: attendanceGame.matchupText,
                          fontSize: 16,
                          color: allowed || attended
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                        if (trailing == null) ...[
                          const SizedBox(height: 4),
                          blockedText,
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 12),
                    trailing,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
