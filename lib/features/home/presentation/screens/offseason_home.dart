import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../attendance/presentation/screens/add_attendance_screen.dart';
import '../../../attendance/presentation/screens/my_attendance_screen.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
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
import '../widgets/my_attendance_section.dart';
import '../widgets/my_team_card.dart';
import '../widgets/opening_prep.dart';

/// 비시즌 홈 (킥오프 1605672 3장). 오늘 경기도, 지난 7일 안에 끝난 경기도 없을
/// 때 홈에 보인다.
///
/// 12월에는 위쪽 면에 MY팀 결산, 그 아래 전력 보강 현황·나의 직관·시즌 1위
/// (KAN-179 B2, 예상도 full/offDec). 다음 시즌 해의 1월 1일부터 개막 전날까지
/// 다음 시즌 일정이 있으면 위쪽 면에 개막 D-day, 그 아래 MY팀 개막 일정과 결산,
/// 맨 아래 전력 보강 현황 한 줄 (KAN-174, 예상도 full/offJan).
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
    // 처음 불러오는 동안만 빈 틀로 자리를 잡는다. 일정이 없거나 실패하면 12월
    // 구성으로 바뀐다 (03b-loading ①·④).
    final loadingPrep = opener != null && opener.isLoading && !opener.hasValue;
    final noTeam = ref.watch(favoriteTeamCodeProvider).value == null;
    final showPick =
        noTeam && ref.watch(myTeamPromptDismissedProvider).value == false;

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
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (loadingPrep) ...[
            OpeningHeroPlaceholder(today: today),
            const OpeningPrepPlaceholder(),
          ] else if (prepOpener != null) ...[
            OpeningHero(opener: prepOpener, today: today),
            if (showPick) const _PickCard(),
            OpeningScheduleSection(opener: prepOpener),
            _TeamReviewSection(year: year),
          ] else ...[
            _ReviewHero(year: year, today: today),
            if (showPick) const _PickCard(),
            const _StoveLeagueSection(),
            if (noTeam) _TeamReviewSection(year: year),
          ],
          _AttendanceSection(year: year),
          _LeadersSection(year: year),
          if (prepOpener != null) const StoveLeagueLink(),
          const SizedBox(height: 16),
          const HomeFooter(),
          const BottomNavSpacer(),
        ],
      ),
    );
  }
}

/// MY팀이 없을 때 위쪽 면 바로 아래의 10개 팀 고르기 칸 (A3, 시즌 홈과 같은
/// 카드). 닫으면 다시 보이지 않는다.
class _PickCard extends StatelessWidget {
  const _PickCard();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: MyTeamPickCard(),
  );
}

/// 12월 위쪽 면: 날짜와 개막 D-day, MY팀 결산(순위·승패·한 줄 기록). 누르면 팀
/// 화면. MY팀이 없으면 한국시리즈 우승팀. 팀 목록을 불러오는 동안이나 불러오지
/// 못하면 날짜와 시즌만 보인다.
class _ReviewHero extends ConsumerWidget {
  const _ReviewHero({required this.year, required this.today});

  final int year;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myTeam = ref.watch(favoriteTeamCodeProvider).value;
    final teams = ref.watch(teamListProvider).value ?? const <TeamSummary>[];
    final dDay = ref
        .watch(seasonOpenerProvider(year + 1))
        .value
        ?.dDayText(today);
    final mine = teams.where((t) => t.teamCode == myTeam).firstOrNull;

    final dateRow = Row(
      children: [
        Text(monthDayWithWeekday(today), style: const TextStyle(fontSize: 14)),
        const Spacer(),
        if (dDay != null)
          Text.rich(
            TextSpan(
              text: '${year + 1} 개막까지 ',
              children: [
                TextSpan(
                  text: dDay,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            style: const TextStyle(fontSize: 14),
          ),
      ],
    );

    return HeroPanel(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dateRow,
          const SizedBox(height: 6),
          if (mine != null)
            _MyTeamReviewHero(team: mine, year: year)
          else if (myTeam == null)
            _ChampionHero(year: year, teams: teams)
          else
            _SeasonLine('${kboTeamVisibleName(myTeam)} $year 시즌'),
        ],
      ),
    );
  }
}

class _SeasonLine extends StatelessWidget {
  const _SeasonLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
  );
}

class _MyTeamReviewHero extends ConsumerWidget {
  const _MyTeamReviewHero({required this.team, required this.year});

  final TeamSummary team;
  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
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
            _SeasonLine('${team.teamName} $year 시즌'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                // 28 이상 큰 숫자는 글자 크기 설정으로 키우지 않는다 (리뷰 2차).
                Text(
                  team.rankLabel,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    height: 1.2,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    team.recordText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 28),
              ],
            ),
            // 글자를 키우면 득점을 빼고 한 줄로 (줄 바꿈 없음, 리뷰 2차).
            Text(
              isLargeText(context)
                  ? team.reviewShortStatsLine
                  : team.reviewStatsLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

/// MY팀이 없을 때: 시즌 마지막 경기(한국시리즈 끝 경기)의 승자를 우승팀으로.
/// 알 수 없으면 시즌만.
class _ChampionHero extends ConsumerWidget {
  const _ChampionHero({required this.year, required this.teams});

  final int year;
  final List<TeamSummary> teams;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastGame = ref.watch(recentGameResultsProvider).value?.firstOrNull;
    final champion = championOf(teams, lastGame?.winnerTeamCode);
    if (champion == null) return _SeasonLine('$year 시즌');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SeasonLine('$year 한국시리즈 우승'),
        const SizedBox(height: 2),
        Text(
          champion.teamName,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

/// 결산 묶음. MY팀이 있으면 한 줄 카드(`LG 2026 결산`, 누르면 팀 화면), 없으면
/// 순위 상위 3팀. 팀 목록을 불러오지 못하면 숨긴다.
class _TeamReviewSection extends ConsumerWidget {
  const _TeamReviewSection({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myTeam = ref.watch(favoriteTeamCodeProvider).value;
    final teams = ref.watch(teamListProvider).value;
    if (teams == null || teams.isEmpty) return const SizedBox.shrink();
    final mine = teams.where((t) => t.teamCode == myTeam).firstOrNull;

    if (mine != null) {
      return Column(
        children: [
          SectionHeader(title: '${mine.teamVisibleName} $year 결산'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppCard(
              onTap: () {
                trackHomeCardTap(ref, 'team_review');
                context.pushNamed(
                  TeamDetailScreen.routeName,
                  pathParameters: {'code': mine.teamCode},
                );
              },
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              child: Row(
                children: [
                  TeamLogo(teamCode: mine.teamCode, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mine.reviewTitle,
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
                          mine.reviewShortStatsLine,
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
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textFaint,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (myTeam != null) return const SizedBox.shrink();
    return Column(
      children: [
        SectionHeader(title: '$year 최종 순위'),
        AppListCard(
          children: [
            for (final team in topTeamsByRank(teams))
              SizedBox(
                height: 52,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${team.rank}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TeamLogo(teamCode: team.teamCode, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          team.teamVisibleName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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
              ),
          ],
        ),
      ],
    );
  }
}

/// 나의 직관 요약 한 줄. 기록하기는 제목 줄 오른쪽. 기록이 없으면 지난 경기를
/// 기록하도록 권한다.
class _AttendanceSection extends ConsumerWidget {
  const _AttendanceSection({required this.year});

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

    final summary = season.summaryFor(favoriteTeamCode);
    return Column(
      children: [
        SectionHeader(
          title: '나의 직관 $year',
          trailing: '기록하기',
          onTrailingTap: add,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: last == null
              ? AttendanceSummaryRow(
                  title: '올해 다녀온 경기가 있나요?',
                  subtitle: '기록해 두면 직관 승률과 다녀온 구장을 볼 수 있어요',
                  onTap: add,
                )
              : AttendanceSummaryRow(
                  title: summary.homeLine,
                  subtitle: summary.visitLine(last.lastVisitText),
                  onTap: () {
                    trackHomeCardTap(ref, 'attendance');
                    ref
                        .read(selectedAttendanceSeasonProvider.notifier)
                        .select(year);
                    context.goNamed(MyAttendanceScreen.routeName);
                  },
                ),
        ),
      ],
    );
  }
}

/// 시즌 1위 목록 (타율, 홈런, 평균자책, 승). 비었거나 불러오지 못하면 숨긴다.
class _LeadersSection extends ConsumerWidget {
  const _LeadersSection({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaders = ref.watch(seasonLeadersProvider(year)).value;
    if (leaders == null || leaders.isEmpty) return const SizedBox.shrink();

    void open() {
      trackHomeCardTap(ref, 'season_leaders');
      context.goNamed('records');
    }

    return Column(
      children: [
        SectionHeader(
          title: '$year 시즌 1위',
          trailing: '기록 전체',
          onTrailingTap: open,
        ),
        AppListCard(
          children: [
            for (final leader in leaders.leaders)
              _LeaderRow(leader: leader, onTap: open),
          ],
        ),
      ],
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.leader, required this.onTap});

  final SeasonLeader leader;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  leader.category,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
              TeamLogo(teamCode: leader.teamCode, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  leader.playerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                leader.value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 전력 보강 현황. MY팀의 영입·잔류·이탈 수, FA 자격 취득 한 줄, 모든 종류의
/// 최근 이동 3건. MY팀이 없으면 전체 구단의 최근 7일 이동 중 3건 (킥오프
/// 2031617 3장). 보일 이동이 없거나 불러오지 못하면 숨긴다.
class _StoveLeagueSection extends ConsumerWidget {
  const _StoveLeagueSection();

  static const _recentCount = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(playerMovementsProvider).value;
    if (data == null || data.isEmpty) return const SizedBox.shrink();
    return _card(context, ref, data);
  }

  Widget _card(BuildContext context, WidgetRef ref, PlayerMovements data) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final team = favoriteTeamCode == null ? null : data.team(favoriteTeamCode);
    final league = team == null
        ? data.recentLeague(movementToday(ref)).moves
        : const <PlayerMovement>[];
    if (team == null && league.isEmpty) return const SizedBox.shrink();
    final faSummary = team?.faEligibleSummary;

    void open() {
      trackHomeCardTap(ref, 'stove_league');
      context.pushNamed(
        PlayerMovementsScreen.routeName,
        queryParameters: {'team': ?favoriteTeamCode},
      );
    }

    Widget row(PlayerMovement m, {required bool league}) => InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: MovementRow(
          movement: m,
          caption: league ? m.leagueViewCaption : m.teamViewCaption,
          showTeamLogo: league,
        ),
      ),
    );

    final rows = team == null
        ? [for (final m in league.take(_recentCount)) row(m, league: true)]
        : [for (final m in team.recent(_recentCount)) row(m, league: false)];

    final updated = data.updatedText;
    final head = team == null
        ? null
        : InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 글자를 키우면 업데이트 날짜를 빼고 한 줄로.
                  _CountLine(
                    incoming: team.incomingCount,
                    stay: team.stayCount,
                    outgoing: team.outgoingCount,
                    updated: isLargeText(context) ? null : updated,
                  ),
                  if (faSummary != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 6),
                      child: Row(
                        children: [
                          const StatusBadge(
                            label: 'FA 자격',
                            tone: BadgeTone.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              faSummary,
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
                    ),
                ],
              ),
            ),
          );

    return Column(
      children: [
        SectionHeader(
          title: '전력 보강 현황',
          trailing: '전체 구단',
          onTrailingTap: open,
        ),
        AppListCard(
          children: [
            if (head != null)
              // 수 줄과 첫 이동 사이에는 구분선을 두지 않는다 (예상도 offDec).
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [head, if (rows.isNotEmpty) rows.first],
              )
            else if (rows.isNotEmpty)
              rows.first,
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text(
                  '아직 등록된 이동이 없어요',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ),
            ...rows.skip(1),
          ],
        ),
      ],
    );
  }
}

/// `영입 3 · 잔류 2 · 이탈 4 · 12.02 업데이트` (들어옴 파랑, 남음 초록, 나감 노랑).
class _CountLine extends StatelessWidget {
  const _CountLine({
    required this.incoming,
    required this.stay,
    required this.outgoing,
    required this.updated,
  });

  final int incoming;
  final int stay;
  final int outgoing;
  final String? updated;

  @override
  Widget build(BuildContext context) {
    TextSpan count(String label, int value, Color color) => TextSpan(
      text: '$label $value',
      style: TextStyle(color: color, fontWeight: FontWeight.w700),
    );
    const dot = TextSpan(text: ' · ');
    final updated = this.updated;
    return Text.rich(
      TextSpan(
        children: [
          count('영입', incoming, AppColors.blue),
          dot,
          count('잔류', stay, AppColors.green),
          dot,
          count('이탈', outgoing, AppColors.amber),
          if (updated != null)
            TextSpan(
              text: ' · $updated',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
        ],
      ),
      style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
    );
  }
}
