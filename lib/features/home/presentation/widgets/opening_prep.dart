import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/domain/entities/game.dart';
import '../../../game/domain/entities/season_opener.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../player_movement/presentation/screens/player_movements_screen.dart';
import '../providers/home_card_providers.dart';
import 'home_section_title.dart';

// 1월 1일부터 개막 전날까지의 비시즌 홈 부품 (KAN-174, 킥오프 6651931 3장,
// 디자인 예상도 opening-schedule-home-workflow/design 01~05). 치수와 문구는
// 05-spec을 따른다.

/// 카운트다운과 일정 카드 아래 간격.
const _sectionGap = 28.0;

/// 큰 개막 카운트다운. 누르는 곳이 아니다.
class OpeningCountdownCard extends ConsumerWidget {
  const OpeningCountdownCard({
    required this.opener,
    required this.today,
    super.key,
  });

  final SeasonOpener opener;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final dDay = opener.dDayText(today) ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: _sectionGap),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.retainSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                opener.countdownTitle(today),
                style: const TextStyle(
                  color: AppColors.retain,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                dDay,
                maxLines: 1,
                style: const TextStyle(
                  color: AppColors.retain,
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                  height: 1.15,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Icon(
                        Icons.calendar_month,
                        size: 16,
                        color: AppColors.textMutedOnTint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        opener.dateLabel,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    opener.countdownCaption(favoriteTeamCode),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMutedOnTint,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// MY팀 개막 일정 카드. MY팀이 없거나, MY팀 일정이 0경기이거나 불러오지
/// 못하면 개막전 카드로 대신한다. MY팀 일정을 불러오는 동안은 제목과 빈 틀로
/// 자리를 잡는다 (리뷰 M2).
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
          loading: () => const _SectionPlaceholder(
            title: 'MY팀 개막 일정',
            height: OpeningPrepPlaceholder.teamCardHeight,
          ),
          error: (error, stackTrace) => _OpenerGamesSection(opener: opener),
        );
  }
}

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
    final rows = [
      for (var i = 0; i < widget.games.length; i++)
        _TeamGameRow(
          game: widget.games[i],
          teamCode: widget.teamCode,
          isOpener: i == 0 && opener.isOpeningGame(widget.games[i]),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: _sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionTitle('MY팀 개막 일정', action: '첫 ${widget.games.length}경기'),
          _ScheduleCard(
            rows: rows,
            extraTitle: _expanded ? '${opener.dateLabel} 개막전 다른 경기' : null,
            extraRows: _expanded
                ? [for (final game in others) _OpenerGameRow(game: game)]
                : const [],
            footer: others.isEmpty
                ? null
                : _ExpandRow(
                    count: others.length,
                    expanded: _expanded,
                    onTap: () => setState(() => _expanded = !_expanded),
                  ),
          ),
        ],
      ),
    );
  }
}

/// MY팀이 없을 때(또는 MY팀 일정 0경기)의 개막전 카드. 누르는 곳이 없다.
class _OpenerGamesSection extends StatelessWidget {
  const _OpenerGamesSection({required this.opener});

  final SeasonOpener opener;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: _sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionTitle(
            '${opener.seasonYear} 개막전',
            action: '${opener.dateLabel} · ${opener.games.length}경기',
          ),
          _ScheduleCard(
            rows: [for (final game in opener.games) _OpenerGameRow(game: game)],
          ),
        ],
      ),
    );
  }
}

/// 일정 카드 틀: surface, 모서리 16, 테두리 line, 안쪽 좌우 16, 줄 사이 1
/// surfaceHigh. 펼치면 [extraTitle] 작은 제목 아래에 [extraRows]를 잇는다.
class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.rows,
    this.extraTitle,
    this.extraRows = const [],
    this.footer,
  });

  final List<Widget> rows;
  final String? extraTitle;
  final List<Widget> extraRows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final extraTitle = this.extraTitle;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._divided(rows),
          if (extraTitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 2),
              child: Text(
                extraTitle,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ..._divided(extraRows),
          ?footer,
        ],
      ),
    );
  }

  static List<Widget> _divided(List<Widget> rows) => [
    for (var i = 0; i < rows.length; i++) ...[
      if (i > 0) const Divider(height: 1, color: AppColors.surfaceHigh),
      rows[i],
    ],
  ];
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
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 76),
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
                  if (game.hasStartTime) ...[
                    const SizedBox(height: 3),
                    Text(
                      game.startTimeLabel,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            TeamLogo(teamCode: game.opponentCodeOf(teamCode), size: 28),
            const SizedBox(width: 10),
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
                      fontWeight: FontWeight.w700,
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
            if (isOpener) const _OpenerBadge(),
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
      fontWeight: FontWeight.w500,
    );
    const mutedStyle = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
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

class _OpenerBadge extends StatelessWidget {
  const _OpenerBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.retainSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        '개막전',
        style: TextStyle(
          color: AppColors.retain,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// `개막전 다른 경기 4개 보기 ⌄` ⇄ `개막전 다른 경기 접기 ⌃`. 줄 전체가 눌리고
/// 펼칠 때만 home_card_tap `opening_schedule`을 남긴다.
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
    return InkWell(
      onTap: () {
        if (!expanded) trackHomeCardTap(ref, 'opening_schedule');
        onTap();
      },
      child: Container(
        height: 44,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.surfaceHigh)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              expanded ? '개막전 다른 경기 접기' : '개막전 다른 경기 $count개 보기',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              expanded ? Icons.expand_less : Icons.expand_more,
              size: 20,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// 개막 일정을 불러오는 동안 카운트다운과 일정 카드 자리를 잡는 빈 틀 (리뷰 M1).
/// 도는 표시와 반짝임은 없다. 일정 카드 높이는 MY팀 유무에 맞춘다.
class OpeningPrepPlaceholder extends ConsumerWidget {
  const OpeningPrepPlaceholder({super.key});

  static const double countdownHeight = 102;

  /// MY팀 경기 5줄 + 펼치기 줄.
  static const double teamCardHeight = 352;

  /// 개막전 경기 5줄.
  static const double openerCardHeight = 244;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTeam = ref.watch(favoriteTeamCodeProvider).value != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: countdownHeight,
          margin: const EdgeInsets.only(bottom: _sectionGap),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        _SectionPlaceholder(
          height: hasTeam ? teamCardHeight : openerCardHeight,
        ),
      ],
    );
  }
}

/// 일정 카드 자리. [title]이 없으면 제목 자리도 150×24 틀로 잡는다.
class _SectionPlaceholder extends StatelessWidget {
  const _SectionPlaceholder({required this.height, this.title});

  final String? title;
  final double height;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Padding(
      padding: const EdgeInsets.only(bottom: _sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            HomeSectionTitle(title)
          else
            Container(
              width: 150,
              height: 24,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          Container(
            height: height,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
          ),
        ],
      ),
    );
  }
}

/// 맨 아래 전력 보강 현황 한 줄 (높이 52). 줄 전체가 눌리고 지금의 전력 보강
/// 현황 화면을 MY팀이 골라진 채로 연다. 지표 값은 카드와 같은 `stove_league`.
class StoveLeagueLink extends ConsumerWidget {
  const StoveLeagueLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          trackHomeCardTap(ref, 'stove_league');
          context.pushNamed(
            PlayerMovementsScreen.routeName,
            queryParameters: {'team': ?favoriteTeamCode},
          );
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: const Padding(
            padding: EdgeInsets.only(left: 16, right: 12),
            child: Row(
              children: [
                Text(
                  '전력 보강 현황',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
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
                Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
