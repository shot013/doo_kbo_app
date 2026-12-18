import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../attendance/presentation/screens/add_attendance_screen.dart';
import '../../../attendance/presentation/screens/my_attendance_screen.dart';
import '../../../attendance/presentation/widgets/attendance_widgets.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';
import '../../../game/domain/entities/season_opener.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../player_movement/domain/entities/player_movement.dart';
import '../../../player_movement/domain/entities/player_movements.dart';
import '../../../player_movement/presentation/providers/player_movement_providers.dart';
import '../../../player_movement/presentation/screens/player_movements_screen.dart';
import '../../../player_movement/presentation/widgets/movement_row.dart';
import '../../../record/domain/entities/season_leaders.dart';
import '../../../record/presentation/providers/record_providers.dart';
import '../../../team/domain/entities/team_summary.dart';
import '../../../team/presentation/providers/team_providers.dart';
import '../../../team/presentation/screens/team_detail_screen.dart';
import '../providers/home_card_providers.dart';
import '../providers/home_mode_providers.dart';
import '../widgets/home_footer.dart';
import '../widgets/home_section_title.dart';
import '../widgets/opening_prep.dart';

/// 비시즌 홈 (킥오프 1605672 3장, 예상도 02·03). 오늘 경기도, 지난 7일 안에
/// 끝난 경기도 없을 때 HOME에 보인다.
///
/// 다음 시즌 해의 1월 1일부터 개막 전날까지 다음 시즌 일정이 있으면 개막 준비
/// 구성(큰 카운트다운, 개막 일정 카드, 맨 아래 전력 보강 현황 한 줄)으로
/// 보인다 (KAN-174, 킥오프 6651931 3장). 그 밖에는 지금 구성(띠, 전력 보강
/// 현황 카드)이다.
class OffseasonHome extends ConsumerWidget {
  const OffseasonHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(endedSeasonYearProvider);
    final today = isoDate(ref.watch(clockProvider)());
    final nextYear = year + 1;
    final newYear = isOpeningPrepSeason(today, nextYear);
    final opener = newYear ? ref.watch(seasonOpenerProvider(nextYear)) : null;
    final openerValue = opener?.value;
    final prepOpener = openerValue != null && openerValue.isOpeningPrep(today)
        ? openerValue
        : null;
    // 처음 불러오는 동안만 빈 틀로 자리를 잡는다. 일정이 없거나 실패하면 지금
    // 구성으로 바뀐다 (03b-loading ①·④).
    final loadingPrep = opener != null && opener.isLoading && !opener.hasValue;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(todayGamesProvider);
        ref.invalidate(recentGameResultsProvider);
        ref.invalidate(teamListProvider);
        ref.invalidate(seasonLeadersProvider(year));
        ref.invalidate(playerMovementsProvider);
        ref.invalidate(seasonOpenerProvider(nextYear));
        ref.invalidate(teamOpeningGamesProvider);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Text(
            '${monthDayLabel(today)} (${koreanWeekday(today)})',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          if (loadingPrep) ...[
            const SizedBox(height: 10),
            const OpeningPrepPlaceholder(),
          ] else if (prepOpener != null) ...[
            const SizedBox(height: 10),
            OpeningCountdownCard(opener: prepOpener, today: today),
            OpeningScheduleSection(opener: prepOpener),
          ] else ...[
            _OpeningCountdown(seasonYear: nextYear, today: today),
            const SizedBox(height: 16),
            const _StoveLeagueCard(),
          ],
          _TeamReviewCard(year: year),
          const SizedBox(height: 28),
          _AttendanceCard(year: year),
          _LeadersCard(year: year),
          const SizedBox(height: 24),
          if (prepOpener != null) ...[
            const StoveLeagueLink(),
            const SizedBox(height: 4),
          ],
          const HomeFooter(),
          const BottomNavSpacer(),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    );
  }
}

class _WideButton extends StatelessWidget {
  const _WideButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.primary = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final trailingIcon = this.trailingIcon;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? AppColors.accent : AppColors.surfaceHigh,
          foregroundColor: primary ? AppColors.onAccent : AppColors.textPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: primary
                ? BorderSide.none
                : const BorderSide(color: AppColors.line),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}

/// MY팀 결산. MY팀이 없으면 리그 결산(우승팀, 상위 3팀)과 MY팀 고르기 버튼.
/// 팀 목록을 불러오지 못하면 카드를 숨긴다.
class _TeamReviewCard extends ConsumerWidget {
  const _TeamReviewCard({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    // 불러오는 중이거나 불러오지 못하면 카드를 숨긴다 (킥오프 3장 표).
    return ref
        .watch(teamListProvider)
        .when(
          data: (teams) => teams.isEmpty
              ? const SizedBox.shrink()
              : _review(teams, favoriteTeamCode),
          loading: () => const SizedBox.shrink(),
          error: (error, stackTrace) => const SizedBox.shrink(),
        );
  }

  Widget _review(List<TeamSummary> teams, String? favoriteTeamCode) {
    final mine = teams.where((t) => t.teamCode == favoriteTeamCode).firstOrNull;

    if (mine != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionTitle('MY팀 $year 결산'),
          _MyTeamReview(team: mine),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionTitle('$year 시즌 결산'),
        _LeagueReview(year: year, teams: teams),
      ],
    );
  }
}

class _MyTeamReview extends ConsumerWidget {
  const _MyTeamReview({required this.team});

  final TeamSummary team;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Card(
      onTap: () {
        trackHomeCardTap(ref, 'team_review');
        context.pushNamed(
          TeamDetailScreen.routeName,
          pathParameters: {'code': team.teamCode},
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TeamLogo(teamCode: team.teamCode, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.teamName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      team.rankText,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                team.recordText,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '승률 ${team.winRateText}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatCell(label: '팀 타율', value: team.battingAverageText),
              const SizedBox(width: 8),
              _StatCell(label: '평균자책', value: team.era),
              const SizedBox(width: 8),
              _StatCell(label: '득점', value: '${team.runsScored}'),
              const SizedBox(width: 8),
              _StatCell(label: '실점', value: '${team.runsAllowed}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

/// 리그 결산: 시즌 마지막 경기(한국시리즈 끝 경기)의 승자를 우승팀으로, 순위
/// 상위 3팀을 보인다.
class _LeagueReview extends ConsumerWidget {
  const _LeagueReview({required this.year, required this.teams});

  final int year;
  final List<TeamSummary> teams;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastGame = ref.watch(recentGameResultsProvider).value?.firstOrNull;
    final champion = championOf(teams, lastGame?.winnerTeamCode);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (champion != null) ...[
            Row(
              children: [
                TeamLogo(teamCode: champion.teamCode, size: 48),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$year 한국시리즈 우승',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      champion.teamName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          for (final team in topTeamsByRank(teams))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${team.rank}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TeamLogo(teamCode: team.teamCode, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      team.teamVisibleName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    team.recordText,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          _WideButton(
            label: 'MY팀 고르고 우리 팀 결산 보기',
            primary: true,
            onPressed: () {
              trackHomeCardTap(ref, 'pick_team');
              showFavoriteTeamPicker(context);
            },
          ),
        ],
      ),
    );
  }
}

/// 나의 직관 요약. 기록이 없으면 지난 경기를 기록하도록 권한다.
class _AttendanceCard extends ConsumerWidget {
  const _AttendanceCard({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(attendanceRecordsProvider);
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final season = list.seasonOf(year);
    final last = season.records.firstOrNull;

    void add() {
      trackHomeCardTap(ref, 'attendance_add');
      context.pushNamed(AddAttendanceScreen.routeName);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionTitle('나의 직관 $year'),
          if (last == null)
            _Card(
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accentSoft,
                    ),
                    child: const Icon(Icons.stadium, color: AppColors.accent),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '올해 다녀온 경기가 있나요?',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '지금 기록해 두면 직관 승률과\n다녀온 구장을 볼 수 있어요',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  _WideButton(
                    label: '지난 직관 기록하기',
                    icon: Icons.add,
                    onPressed: add,
                  ),
                ],
              ),
            )
          else
            _Card(
              onTap: () {
                trackHomeCardTap(ref, 'attendance');
                ref
                    .read(selectedAttendanceSeasonProvider.notifier)
                    .select(year);
                context.goNamed(MyAttendanceScreen.routeName);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AttendanceSummaryCells(
                    summary: season.summaryFor(favoriteTeamCode),
                    showStadiumNames: false,
                    cellColor: AppColors.surfaceHigh,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    last.lastAttendanceText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _WideButton(
                    label: '지난 직관 기록하기',
                    icon: Icons.add,
                    onPressed: add,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 시즌 1위 (타율, 홈런, 평균자책, 승). 비었거나 불러오지 못하면 숨긴다.
class _LeadersCard extends ConsumerWidget {
  const _LeadersCard({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 불러오는 중이거나, 비었거나, 불러오지 못하면 카드를 숨긴다 (킥오프 3장 표).
    return ref
        .watch(seasonLeadersProvider(year))
        .when(
          data: (leaders) => leaders.isEmpty
              ? const SizedBox.shrink()
              : _leaders(context, ref, leaders),
          loading: () => const SizedBox.shrink(),
          error: (error, stackTrace) => const SizedBox.shrink(),
        );
  }

  Widget _leaders(BuildContext context, WidgetRef ref, SeasonLeaders leaders) {
    void open() {
      trackHomeCardTap(ref, 'season_leaders');
      context.goNamed('records');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionTitle('$year 시즌 1위', action: '기록 전체 보기', onAction: open),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            for (final leader in leaders.leaders)
              _LeaderTile(leader: leader, onTap: open),
          ],
        ),
      ],
    );
  }
}

class _LeaderTile extends StatelessWidget {
  const _LeaderTile({required this.leader, required this.onTap});

  final SeasonLeader leader;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                leader.title,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              Text(
                leader.value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                leader.playerLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 개막 카운트다운 띠. 다음 시즌 일정이 없거나 불러오지 못하면 숨긴다.
class _OpeningCountdown extends ConsumerWidget {
  const _OpeningCountdown({required this.seasonYear, required this.today});

  final int seasonYear;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(seasonOpenerProvider(seasonYear))
        .when(
          data: (opener) =>
              opener == null ? const SizedBox.shrink() : _band(ref, opener),
          loading: () => const SizedBox.shrink(),
          error: (error, stackTrace) => const SizedBox.shrink(),
        );
  }

  Widget _band(WidgetRef ref, SeasonOpener opener) {
    final dDay = opener.dDayText(today);
    if (dDay == null) return const SizedBox.shrink();
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month, color: AppColors.retain, size: 18),
            const SizedBox(width: 8),
            Text(
              '${opener.seasonYear} 개막까지 ',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
            ),
            Text(
              dDay,
              style: const TextStyle(
                color: AppColors.retain,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                opener.matchupText(favoriteTeamCode),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 전력 보강 현황. MY팀의 영입·잔류·이탈 수와 모든 종류의 최근 이동 3건,
/// MY팀이 없으면 전체 구단의 최근 7일 이동 중 3건 (킥오프 2031617 3장).
/// 보일 이동이 없거나 불러오지 못하면 숨긴다.
class _StoveLeagueCard extends ConsumerWidget {
  const _StoveLeagueCard();

  static const _recentCount = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(playerMovementsProvider)
        .when(
          data: (data) => data.isEmpty
              ? const SizedBox.shrink()
              : _card(context, ref, data),
          loading: () => const SizedBox.shrink(),
          error: (error, stackTrace) => const SizedBox.shrink(),
        );
  }

  Widget _card(BuildContext context, WidgetRef ref, PlayerMovements data) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final team = favoriteTeamCode == null ? null : data.team(favoriteTeamCode);
    final league = team == null
        ? data.recentLeague(movementToday(ref)).moves
        : const <PlayerMovement>[];
    final faSummary = team?.faEligibleSummary;
    if (team == null && league.isEmpty) return const SizedBox.shrink();

    void open() {
      trackHomeCardTap(ref, 'stove_league');
      context.pushNamed(
        PlayerMovementsScreen.routeName,
        queryParameters: {'team': ?favoriteTeamCode},
      );
    }

    final rows = team == null
        ? [
            for (final m in league.take(_recentCount))
              MovementRow(
                movement: m,
                caption: m.leagueViewCaption,
                showTeamLogo: true,
              ),
          ]
        : [
            for (final m in team.recent(_recentCount))
              MovementRow(movement: m, caption: m.teamViewCaption),
          ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionTitle(
            '전력 보강 현황',
            action: team == null ? '최근 소식' : 'MY팀 바꾸기',
            onAction: team == null
                ? null
                : () => showFavoriteTeamPicker(context),
          ),
          _Card(
            onTap: open,
            child: Column(
              children: [
                if (team != null)
                  Row(
                    children: [
                      TeamLogo(teamCode: team.teamCode, size: 28),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          kboTeamVisibleName(team.teamCode),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _CountChip('영입 ${team.incomingCount}', AppColors.accent),
                      const SizedBox(width: 6),
                      _CountChip('잔류 ${team.stayCount}', AppColors.retain),
                      const SizedBox(width: 6),
                      _CountChip(
                        '이탈 ${team.outgoingCount}',
                        AppColors.textMuted,
                      ),
                    ],
                  ),
                if (faSummary != null) _FaEligibleLine(faSummary),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      '아직 등록된 이동이 없어요.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0 || team != null)
                      const Divider(height: 1, color: AppColors.surfaceHigh),
                    rows[i],
                  ],
                const SizedBox(height: 12),
                _WideButton(
                  label: '전체 구단 현황 보기',
                  trailingIcon: Icons.chevron_right,
                  onPressed: open,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// MY팀 FA 자격 취득 한 줄 요약 (예상도 fa-eligible-workflow/01).
class _FaEligibleLine extends StatelessWidget {
  const _FaEligibleLine(this.summary);

  final String summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const _CountChip('FA 자격', AppColors.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _softOf(color),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color == AppColors.textMuted
              ? AppColors.textMutedOnTint
              : color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 배지 글자색에 맞는 연한 바탕.
Color _softOf(Color color) => switch (color) {
  AppColors.accent => AppColors.accentSoft,
  AppColors.retain => AppColors.retainSoft,
  AppColors.info => AppColors.infoSoft,
  _ => AppColors.mutedSoft,
};
