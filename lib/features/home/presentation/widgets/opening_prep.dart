import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/domain/entities/game.dart';
import '../../../game/domain/entities/season_opener.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../player_movement/presentation/screens/player_movements_screen.dart';
import '../providers/home_card_providers.dart';

// 1월 1일부터 개막 전날까지의 비시즌 홈 부품 (KAN-174, 킥오프 6651931 3장).
// 모양은 KAN-179 예상도 full/offJan을 따른다.

/// 위쪽 면의 개막 D-day: 윗줄 `01.01 (금) · 2027 시즌 개막까지`, 큰 `D-78`,
/// 오른쪽에 MY팀 개막전 날짜·시각과 `개막전 · 잠실 두산전`. 누르는 곳이 아니다.
class OpeningHero extends ConsumerWidget {
  const OpeningHero({required this.opener, required this.today, super.key});

  final SeasonOpener opener;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    // 28 이상 큰 숫자는 글자 크기 설정으로 키우지 않는다 (리뷰 2차).
    final dDay = Text(
      opener.dDayText(today) ?? '',
      maxLines: 1,
      textScaler: TextScaler.noScaling,
      style: const TextStyle(
        fontSize: 64,
        fontWeight: FontWeight.w900,
        letterSpacing: -2,
        height: 1.1,
      ),
    );
    return HeroPanel(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${monthDayWithWeekday(today)} · ${opener.countdownTitle(today)}',
            style: const TextStyle(fontSize: 14),
          ),
          if (isLargeText(context)) ...[
            // 글자를 키우면 개막전 날짜와 경기를 D-day 아래 줄로 (줄 바꿈 없음).
            dDay,
            Text(
              opener.heroDateTime(favoriteTeamCode),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              opener.heroCaption(favoriteTeamCode),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                dDay,
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          opener.heroDateTime(favoriteTeamCode),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          opener.heroCaption(favoriteTeamCode),
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// 개막 일정을 불러오는 동안의 위쪽 면: 날짜만 두고 D-day 자리를 비워 높이를
/// 잡는다. 도는 표시는 없다.
class OpeningHeroPlaceholder extends StatelessWidget {
  const OpeningHeroPlaceholder({required this.today, super.key});

  final String today;

  @override
  Widget build(BuildContext context) {
    return HeroPanel(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            monthDayWithWeekday(today),
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: OpeningPrepPlaceholder.heroGap),
        ],
      ),
    );
  }
}

/// MY팀 개막 일정. MY팀이 없거나, MY팀 일정이 0경기이거나 불러오지 못하면
/// 개막전 목록으로 대신한다. MY팀 일정을 불러오는 동안은 제목과 빈 틀로 자리를
/// 잡는다 (리뷰 M2).
class OpeningScheduleSection extends ConsumerWidget {
  const OpeningScheduleSection({required this.opener, super.key});

  final SeasonOpener opener;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamCode = ref.watch(favoriteTeamCodeProvider).value;
    if (teamCode == null) return _OpenerGamesSection(opener: opener);

    final key = (teamCode: teamCode, seasonYear: opener.seasonYear);
    return ref
        .watch(teamOpeningGamesProvider(key))
        .when(
          data: (games) => games.isEmpty
              ? _OpenerGamesSection(opener: opener)
              : _TeamScheduleSection(
                  opener: opener,
                  teamCode: teamCode,
                  games: games,
                ),
          loading: () => Column(
            children: [
              SectionHeader(title: _scheduleTitle(teamCode)),
              const SkeletonCard(lines: 5),
            ],
          ),
          error: (error, stackTrace) => _OpenerGamesSection(opener: opener),
        );
  }
}

/// 예: `LG 개막 일정`
String _scheduleTitle(String teamCode) =>
    '${kboTeamVisibleName(teamCode)} 개막 일정';

class _TeamScheduleSection extends StatefulWidget {
  const _TeamScheduleSection({
    required this.opener,
    required this.teamCode,
    required this.games,
  });

  final SeasonOpener opener;
  final String teamCode;
  final List<Game> games;

  @override
  State<_TeamScheduleSection> createState() => _TeamScheduleSectionState();
}

class _TeamScheduleSectionState extends State<_TeamScheduleSection> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final opener = widget.opener;
    final others = opener.otherGames(widget.teamCode);
    return Column(
      children: [
        SectionHeader(
          title: _scheduleTitle(widget.teamCode),
          trailing: '첫 ${widget.games.length}경기',
        ),
        AppListCard(
          children: [
            for (final (index, game) in widget.games.indexed)
              _TeamGameRow(
                game: game,
                teamCode: widget.teamCode,
                isOpener: index == 0 && opener.isOpeningGame(game),
              ),
            if (_expanded) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  '${opener.dateLabel} 개막전 다른 경기',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              for (final game in others) _OpenerGameRow(game: game),
            ],
            if (others.isNotEmpty)
              _ExpandRow(
                count: others.length,
                expanded: _expanded,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
          ],
        ),
      ],
    );
  }
}

/// MY팀이 없을 때(또는 MY팀 일정 0경기)의 개막전 목록. 누르는 곳이 없다.
class _OpenerGamesSection extends StatelessWidget {
  const _OpenerGamesSection({required this.opener});

  final SeasonOpener opener;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SectionHeader(
          title: '${opener.seasonYear} 개막전',
          trailing: '${opener.dateLabel} · ${opener.games.length}경기',
        ),
        AppListCard(
          children: [
            for (final game in opener.games) _OpenerGameRow(game: game),
          ],
        ),
      ],
    );
  }
}

/// MY팀 경기 줄: 날짜·시각 | 상대 로고 | 상대전, 홈·구장 | 개막전 배지.
class _TeamGameRow extends StatelessWidget {
  const _TeamGameRow({
    required this.game,
    required this.teamCode,
    required this.isOpener,
  });

  final Game game;
  final String teamCode;
  final bool isOpener;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    monthDayWithWeekday(game.gameDate),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (game.hasStartTime)
                    Text(
                      game.startTimeLabel,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            TeamLogo(teamCode: game.opponentCodeOf(teamCode), size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.opponentLabelOf(teamCode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    game.homeAwayPlaceOf(teamCode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isOpener)
              const StatusBadge(label: '개막전', tone: BadgeTone.accent),
          ],
        ),
      ),
    );
  }
}

/// 개막전 경기 줄: 시각 | 홈 로고 홈 vs 원정 원정 로고 | 구장. 왼쪽이 홈 팀.
/// 폭이 모자라면 구장 글자부터 말줄임한다.
class _OpenerGameRow extends StatelessWidget {
  const _OpenerGameRow({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    const nameStyle = TextStyle(
      color: AppColors.textPrimary,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    const mutedStyle = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(
                game.startTimeOrEmpty,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
            TeamLogo(teamCode: game.homeTeamCode, size: 24),
            const SizedBox(width: 6),
            Text(game.homeTeamVisibleName, style: nameStyle),
            const Text('  vs  ', style: mutedStyle),
            Text(game.awayTeamVisibleName, style: nameStyle),
            const SizedBox(width: 6),
            TeamLogo(teamCode: game.awayTeamCode, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                game.stadium ?? '',
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mutedStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `개막전 다른 경기 4개 ⌄` ⇄ `개막전 다른 경기 접기 ⌃` (강조색). 줄 전체가
/// 눌리고 펼칠 때만 home_card_tap `opening_schedule`을 남긴다.
class _ExpandRow extends ConsumerWidget {
  const _ExpandRow({
    required this.count,
    required this.expanded,
    required this.onTap,
  });

  final int count;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = HeroColors.of(context).accent;
    return InkWell(
      onTap: () {
        if (!expanded) trackHomeCardTap(ref, 'opening_schedule');
        onTap();
      },
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              expanded ? '개막전 다른 경기 접기' : '개막전 다른 경기 $count개',
              style: TextStyle(
                color: accent,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: accent,
            ),
          ],
        ),
      ),
    );
  }
}

/// 개막 일정을 불러오는 동안 일정 목록 자리를 잡는 빈 틀 (리뷰 M1). 반짝임은
/// 없다. 줄 수는 MY팀 유무에 맞춘다.
class OpeningPrepPlaceholder extends ConsumerWidget {
  const OpeningPrepPlaceholder({super.key});

  /// 위쪽 면에서 D-day 줄이 차지하는 높이.
  static const double heroGap = 70;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTeam = ref.watch(favoriteTeamCodeProvider).value != null;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: SkeletonCard(lines: hasTeam ? 6 : 5),
    );
  }
}

/// 맨 아래 전력 보강 현황 한 줄. 줄 전체가 눌리고 지금의 전력 보강 현황 화면을
/// MY팀이 골라진 채로 연다. 지표 값은 12월 묶음과 같은 `stove_league`.
class StoveLeagueLink extends ConsumerWidget {
  const StoveLeagueLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        onTap: () {
          trackHomeCardTap(ref, 'stove_league');
          context.pushNamed(
            PlayerMovementsScreen.routeName,
            queryParameters: {'team': ?favoriteTeamCode},
          );
        },
        child: const Row(
          children: [
            Text(
              '전력 보강 현황',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'FA·트레이드·방출 소식',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textFaint),
          ],
        ),
      ),
    );
  }
}
