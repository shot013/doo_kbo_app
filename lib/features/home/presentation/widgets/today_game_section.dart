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
import '../../../attendance/domain/entities/attendance_record.dart';
import '../../../attendance/domain/entities/attendance_source.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../attendance/presentation/widgets/attendance_toggle.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/domain/entities/game.dart';
import '../../../game/domain/entities/game_status.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../game/presentation/screens/game_preview_screen.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';
import '../../domain/entities/today_games.dart';
import '../providers/home_card_providers.dart';
import 'my_team_card.dart';

/// 시즌 홈 맨 위: 위쪽 면(MY팀 순위와 흐름)과 그 위로 겹친 카드(KAN-179 B1,
/// 예상도 full/01). 카드는 오늘 MY팀 경기(더블헤더면 1차전부터 두 장), 취소된
/// MY팀 경기와 다음 경기, MY팀 경기가 없는 날의 다음 경기, MY팀이 없으면
/// 팀을 바로 고르는 칸(A3, 닫으면 카드 없이 위쪽 면만).
class SeasonHomeTop extends ConsumerWidget {
  const SeasonHomeTop({super.key});

  /// 카드가 위쪽 면에 겹치는 높이.
  static const overlap = 70.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(favoriteTeamCodeProvider);
    final myTeam = favorite.value;
    final Widget? card;
    if (!favorite.hasValue) {
      // MY팀 값을 읽기 전에 모든 경기를 그렸다가 바꾸지 않도록 기다린다.
      card = const SkeletonCard(margin: EdgeInsets.zero);
    } else if (myTeam == null) {
      final dismissed = ref.watch(myTeamPromptDismissedProvider).value;
      card = dismissed == false ? const MyTeamPickCard() : null;
    } else {
      card = ref
          .watch(todayGamesProvider)
          .when(
            data: (games) => _MyGameCards(TodayGames.split(games, myTeam)),
            loading: () => const SkeletonCard(margin: EdgeInsets.zero),
            error: (error, stackTrace) => ErrorRetryCard(
              error: error,
              what: '경기 정보',
              margin: EdgeInsets.zero,
              onRetry: () => ref.invalidate(todayGamesProvider),
            ),
          );
    }

    const header = SeasonHeroHeader();
    if (card == null) {
      return const HeroPanel(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: header,
      );
    }
    return HeroOverlap(
      heroPadding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      overlap: overlap,
      hero: header,
      card: card,
    );
  }
}

/// 오늘 MY팀 경기 카드들. 경기가 없으면 다음 경기 카드.
class _MyGameCards extends StatelessWidget {
  const _MyGameCards(this.games);

  final TodayGames games;

  @override
  Widget build(BuildContext context) {
    final myTeam = games.myTeamCode!;
    if (games.myGames.isEmpty) return _NoGameCard(teamCode: myTeam);
    final last = games.myGames.length - 1;
    return Column(
      children: [
        for (final (index, game) in games.myGames.indexed) ...[
          if (index > 0) const SizedBox(height: 12),
          if (game.isCancelledOrPostponed)
            _CancelledGameCard(
              game: game,
              myTeamCode: myTeam,
              // MY팀 경기가 모두 취소·연기된 날은 마지막 카드에 다음 경기를 적는다.
              showNextGame: index == last && games.needsNextGame,
            )
          else
            _MyGameCard(game: game, myTeamCode: myTeam),
        ],
      ],
    );
  }
}

void _openGame(BuildContext context, WidgetRef ref, Game game, String card) {
  trackHomeCardTap(ref, card);
  if (game.isFinished) {
    context.pushNamed(
      GameSummaryScreen.routeName,
      queryParameters: {'date': game.gameDate, 'gameId': game.id},
    );
  } else {
    context.pushNamed(
      GamePreviewScreen.routeName,
      pathParameters: {'id': game.id},
      extra: game,
    );
  }
}

/// 직관 버튼을 보일지. 취소·연기 경기는 숨기되, 이미 체크한 경기는 뺄 수 있게 남긴다.
bool _showAttend(Game game, {required bool attended, required DateTime now}) =>
    attended ||
    canAttend(
      gameDate: game.gameDate,
      status: game.status,
      today: isoDate(now),
    );

Future<void> _toggle(BuildContext context, WidgetRef ref, Game game) =>
    toggleAttendance(
      context,
      ref,
      game: AttendanceGame.fromGame(game),
      source: AttendanceSource.home,
    );

/// 오늘 MY팀 경기 카드 (예상도 full/01 경기 전·경기 중·경기 끝). 끝난 경기는
/// 경기 요약, 나머지는 경기 프리뷰로 간다.
class _MyGameCard extends ConsumerWidget {
  const _MyGameCard({required this.game, required this.myTeamCode});

  final Game game;
  final String myTeamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final attended = ref.watch(
      attendanceRecordsProvider.select((list) => list.contains(game.id)),
    );
    final showButton = _showAttend(game, attended: attended, now: now);

    return AppCard(
      onTap: () => _openGame(context, ref, game, 'today_game'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHead(game: game, now: now),
          const SizedBox(height: 12),
          Row(
            children: [
              _Side(
                teamCode: game.awayTeamCode,
                name: game.awayTeamVisibleName,
                starter: game.awayStarterPitcher,
                alignEnd: false,
              ),
              Expanded(
                child: game.hasScore
                    ? BigScore(
                        away: game.awayScore!,
                        home: game.homeScore!,
                        accentHome: game.homeTeamCode == myTeamCode,
                        accentAway: game.awayTeamCode == myTeamCode,
                      )
                    : const Text(
                        'VS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textFaint,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              _Side(
                teamCode: game.homeTeamCode,
                name: game.homeTeamVisibleName,
                starter: game.homeStarterPitcher,
                alignEnd: true,
              ),
            ],
          ),
          if (showButton) ...[
            const SizedBox(height: 16),
            HeroAttendButton(
              label: attendButtonLabel(game, attended: attended),
              attended: attended,
              onPressed: () => _toggle(context, ref, game),
            ),
          ],
        ],
      ),
    );
  }
}

/// 카드 윗줄 (13, 보조 글자).
/// 예정 `18:30 잠실 · 경기 예정`(시작 시각이 지났으면 오른쪽에 `18:00 기준`),
/// 경기 중 `오늘 잠실 ● 5회말 … 20:00 기준`, 끝남 `잠실 · 경기 종료 … 경기 요약 >`.
class _CardHead extends StatelessWidget {
  const _CardHead({required this.game, required this.now});

  final Game game;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final stadium = game.stadium ?? '';
    final baseTime = game.baseTimeLabel(now);
    final List<Widget> left;
    Widget? right = baseTime == null ? null : Text(baseTime);
    switch (game.status) {
      case GameStatus.inProgress:
        left = [
          Text(stadium.isEmpty ? '오늘' : '오늘 $stadium'),
          const SizedBox(width: 6),
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.live,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            game.currentInning ?? '진행 중',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ];
      case GameStatus.finished:
        left = [
          Text([stadium, '경기 종료'].where((s) => s.isNotEmpty).join(' · ')),
        ];
        right = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '경기 요약',
              style: TextStyle(color: hero.accent, fontWeight: FontWeight.w700),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: hero.accent),
          ],
        );
      case GameStatus.scheduled || GameStatus.cancelled || GameStatus.postponed:
        final place = game.metaPlaceLabel;
        left = [
          Flexible(
            child: Text(
              [if (place.isNotEmpty) place, '경기 예정'].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ];
    }
    return DefaultTextStyle.merge(
      style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      child: Row(children: [...left, const Spacer(), ?right]),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.teamCode,
    required this.name,
    required this.starter,
    required this.alignEnd,
  });

  final String teamCode;
  final String name;
  final String? starter;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final starter = this.starter;
    return SizedBox(
      width: 96,
      child: Column(
        crossAxisAlignment: alignEnd
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          TeamLogo(teamCode: teamCode, size: 44),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            starter == null || starter.isEmpty ? '' : '선발 $starter',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// 큰 점수 `2 : 3`. 이긴 쪽(비기면 둘 다)은 굵게, MY팀 점수는 강조색, 진 쪽은
/// 보조 글자색과 얇은 굵기 (리뷰 1차 반영 규칙). 글자를 키워도 38에서 멈춘다.
class BigScore extends StatelessWidget {
  const BigScore({
    required this.away,
    required this.home,
    this.accentAway = false,
    this.accentHome = false,
    super.key,
  });

  final int away;
  final int home;
  final bool accentAway;
  final bool accentHome;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final large = isLargeText(context);
    TextSpan part(int score, int other, bool accent) {
      final winning = score >= other;
      return TextSpan(
        text: '$score',
        style: TextStyle(
          color: !winning
              ? AppColors.textMuted
              : accent
              ? hero.accent
              : AppColors.textPrimary,
          fontWeight: winning ? FontWeight.w900 : FontWeight.w500,
        ),
      );
    }

    return MediaQuery.withNoTextScaling(
      child: Text.rich(
        TextSpan(
          children: [
            part(away, home, accentAway),
            const TextSpan(
              text: ' : ',
              style: TextStyle(
                fontSize: 26,
                color: AppColors.textFaint,
                fontWeight: FontWeight.w500,
              ),
            ),
            part(home, away, accentHome),
          ],
        ),
        textAlign: TextAlign.center,
        maxLines: 1,
        style: TextStyle(fontSize: large ? 38 : 46, letterSpacing: 1),
      ),
    );
  }
}

/// MY팀 경기 카드의 폭 전체 직관 버튼 (높이 48, 모서리 16). 체크 전에는 위쪽 면
/// 색 바탕에 `+`, 체크 뒤에는 옅은 강조색 바탕에 `✓` (예상도 full/01).
class HeroAttendButton extends StatelessWidget {
  const HeroAttendButton({
    required this.label,
    required this.attended,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool attended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final foreground = attended ? hero.onSoft : hero.onHero;
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: attended ? hero.soft : hero.hero,
          foregroundColor: foreground,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              attended ? Icons.check_rounded : Icons.add_rounded,
              size: 22,
              color: foreground,
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1)),
          ],
        ),
      ),
    );
  }
}

/// 취소·연기된 MY팀 경기 (예상도 full/01 "MY팀 경기 우천 취소").
class _CancelledGameCard extends ConsumerWidget {
  const _CancelledGameCard({
    required this.game,
    required this.myTeamCode,
    required this.showNextGame,
  });

  final Game game;
  final String myTeamCode;
  final bool showNextGame;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final attended = ref.watch(
      attendanceRecordsProvider.select((list) => list.contains(game.id)),
    );
    final place = [
      if (game.hasStartTime) game.startTimeLabel,
      if ((game.stadium ?? '').isNotEmpty) game.stadium!,
    ].join(' ');
    const nameStyle = TextStyle(
      color: AppColors.textPrimary,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    return AppCard(
      onTap: () => _openGame(context, ref, game, 'today_game'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  place,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
              StatusBadge(
                label: game.status == GameStatus.postponed ? '경기 연기' : '경기 취소',
                tone: BadgeTone.gray,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TeamLogo(teamCode: game.awayTeamCode, size: 36),
              const SizedBox(width: 10),
              Text(game.awayTeamVisibleName, style: nameStyle),
              const Expanded(
                child: Text(
                  '경기가 열리지 않았어요',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 15),
                ),
              ),
              Text(game.homeTeamVisibleName, style: nameStyle),
              const SizedBox(width: 10),
              TeamLogo(teamCode: game.homeTeamCode, size: 36),
            ],
          ),
          if (_showAttend(game, attended: attended, now: now)) ...[
            const SizedBox(height: 16),
            HeroAttendButton(
              label: attendButtonLabel(game, attended: attended),
              attended: attended,
              onPressed: () => _toggle(context, ref, game),
            ),
          ],
          if (showNextGame) _NextGameRow(teamCode: myTeamCode),
        ],
      ),
    );
  }
}

/// 오늘 MY팀 경기가 없는 날 (예상도 full/01 "MY팀 경기 없는 날").
class _NoGameCard extends StatelessWidget {
  const _NoGameCard({required this.teamCode});

  final String teamCode;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '오늘은 ${kboTeamVisibleName(teamCode)} 경기가 없어요',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          _NextGameRow(teamCode: teamCode),
        ],
      ),
    );
  }
}

/// 구분선 아래 `[상대 로고] 다음 경기 / 04.21 (화) 18:30 · 수원 · KT전` (KAN-153 B3).
/// 누르는 동작은 없다. 불러오는 동안 같은 높이로 자리를 잡고, 일정이 없거나
/// 불러오지 못하면 줄을 숨긴다.
class _NextGameRow extends ConsumerWidget {
  const _NextGameRow({required this.teamCode});

  final String teamCode;

  static const _height = 44.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nextGameProvider(teamCode));
    if (next.isLoading && !next.hasValue) {
      return const SizedBox(height: 12 + 13 + _height);
    }
    final game = next.value;
    if (game == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          TeamLogo(teamCode: game.opponentCodeOf(teamCode), size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '다음 경기',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                Text(
                  game.nextGameLabel(teamCode),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// MY팀 경기가 아닌 오늘 경기 한 줄 목록 (A2·B12, 예상도 full/01). MY팀이 없거나
/// MY팀 경기가 없는 날은 제목이 "오늘 경기"이고 모든 경기를 보인다.
class OtherGamesSection extends ConsumerWidget {
  const OtherGamesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(favoriteTeamCodeProvider);
    if (!favorite.hasValue) return const SizedBox.shrink();
    final myTeam = favorite.value;
    final gamesAsync = ref.watch(todayGamesProvider);

    // MY팀이 있으면 오류·불러오는 중은 위 카드가 보인다.
    if (myTeam != null && !gamesAsync.hasValue) return const SizedBox.shrink();
    if (gamesAsync.hasError && !gamesAsync.hasValue) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: ErrorRetryCard(
          error: gamesAsync.error!,
          what: '경기 정보',
          onRetry: () => ref.invalidate(todayGamesProvider),
        ),
      );
    }
    final games = gamesAsync.value;
    if (games == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 20),
        child: SkeletonCard(lines: 4),
      );
    }

    final split = TodayGames.split(games, myTeam);
    final all = myTeam == null || split.myGames.isEmpty;
    final list = myTeam == null ? games : split.otherGames;
    if (list.isEmpty) {
      if (myTeam != null) return const SizedBox.shrink();
      return const Column(
        children: [
          SectionHeader(title: '오늘 경기'),
          EmptyStateCard(title: '오늘은 경기가 없어요'),
        ],
      );
    }
    return Column(
      children: [
        SectionHeader(
          title: all ? '오늘 경기' : '다른 경기',
          trailing: '경기 ${list.length}',
          emphasize: true,
        ),
        AppListCard(children: [for (final game in list) _GameRow(game: game)]),
      ],
    );
  }
}

/// 오늘 경기 한 줄: 구장·상태, 두 팀과 점수, 작은 직관 버튼. 글자를 키운 기기에서는
/// 윗줄 구장·상태·버튼, 아랫줄 두 팀·점수의 두 줄 (리뷰 2차 N1).
class _GameRow extends ConsumerWidget {
  const _GameRow({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final attended = ref.watch(
      attendanceRecordsProvider.select((list) => list.contains(game.id)),
    );
    final showButton = _showAttend(game, attended: attended, now: now);
    final button = showButton
        ? SmallAttendButton(
            attended: attended,
            onPressed: () => _toggle(context, ref, game),
          )
        : const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('-', style: TextStyle(color: AppColors.textFaint)),
          );
    final large = isLargeText(context);
    final stadium = game.stadium ?? '';
    final state = gameRowStateLabel(game);

    final score = game.hasScore
        ? RowScore(away: game.awayScore!, home: game.homeScore!)
        : const Text(
            'vs',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textFaint, fontSize: 13),
          );
    const nameStyle = TextStyle(
      color: AppColors.textPrimary,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );

    final Widget body;
    if (large) {
      body = Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: stadium,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: stadium.isEmpty ? state : ' · $state'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
                button,
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  TeamLogo(teamCode: game.awayTeamCode, size: 22),
                  const SizedBox(width: 8),
                  Text(game.awayTeamVisibleName, style: nameStyle),
                  Expanded(child: score),
                  Text(game.homeTeamVisibleName, style: nameStyle),
                  const SizedBox(width: 8),
                  TeamLogo(teamCode: game.homeTeamCode, size: 22),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      body = SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 6),
          child: Row(
            children: [
              SizedBox(
                width: 46,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stadium,
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    Text(
                      state,
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TeamLogo(teamCode: game.awayTeamCode, size: 22),
              const SizedBox(width: 8),
              SizedBox(
                width: 34,
                child: Text(
                  game.awayTeamVisibleName,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: nameStyle,
                ),
              ),
              SizedBox(width: 50, child: score),
              SizedBox(
                width: 34,
                child: Text(
                  game.homeTeamVisibleName,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  textAlign: TextAlign.right,
                  style: nameStyle,
                ),
              ),
              const SizedBox(width: 8),
              TeamLogo(teamCode: game.homeTeamCode, size: 22),
              const Spacer(),
              button,
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => _openGame(context, ref, game, 'today_game'),
      child: body,
    );
  }
}

/// 한 줄 목록의 상태 글자. 예정은 시작 시각, 경기 중은 이닝.
String gameRowStateLabel(Game game) => switch (game.status) {
  GameStatus.scheduled => game.hasStartTime ? game.startTimeLabel : '경기 예정',
  GameStatus.inProgress => game.currentInning ?? '진행 중',
  GameStatus.finished => '경기 종료',
  GameStatus.cancelled => '경기 취소',
  GameStatus.postponed => '경기 연기',
};

/// 한 줄 목록의 점수 `1 : 4` (18). 이긴 쪽(비기면 둘 다) 굵게.
class RowScore extends StatelessWidget {
  const RowScore({required this.away, required this.home, super.key});

  final int away;
  final int home;

  @override
  Widget build(BuildContext context) {
    TextSpan part(int score, int other) {
      final winning = score >= other;
      return TextSpan(
        text: '$score',
        style: TextStyle(
          color: winning ? AppColors.textPrimary : AppColors.textMuted,
          fontWeight: winning ? FontWeight.w800 : FontWeight.w500,
        ),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          part(away, home),
          const TextSpan(
            text: ' : ',
            style: TextStyle(color: AppColors.textFaint),
          ),
          part(home, away),
        ],
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      style: const TextStyle(fontSize: 18),
    );
  }
}

/// 다른 경기 줄의 작은 직관 버튼 (높이 28, 모서리 8, 누르는 넓이 48). 체크 전에는
/// 옅은 강조색, 체크 뒤에는 강조색 바탕 (KAN-153 확정 글자 그대로).
class SmallAttendButton extends StatelessWidget {
  const SmallAttendButton({
    required this.attended,
    required this.onPressed,
    super.key,
  });

  final bool attended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final foreground = attended ? Colors.white : hero.onSoft;
    return Semantics(
      button: true,
      label: attended ? '직관한 경기예요' : '이 경기 직관',
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('smallAttendButton'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Container(
            height: 28,
            padding: const EdgeInsets.fromLTRB(6, 0, 9, 0),
            decoration: BoxDecoration(
              color: attended ? hero.accent : hero.soft,
              borderRadius: BorderRadius.circular(AppRadius.badge),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  attended ? Icons.check_rounded : Icons.add_rounded,
                  size: 16,
                  color: foreground,
                ),
                const SizedBox(width: 2),
                Text(
                  '직관',
                  style: TextStyle(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
