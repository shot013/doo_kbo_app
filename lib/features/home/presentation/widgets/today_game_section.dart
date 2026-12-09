import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/matchup_row.dart';
import '../../../attendance/domain/entities/attendance_record.dart';
import '../../../attendance/domain/entities/attendance_source.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../attendance/presentation/widgets/attendance_toggle.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';
import '../../../game/domain/entities/game.dart';
import '../../../game/domain/entities/game_status.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../game/presentation/screens/game_preview_screen.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';
import '../../domain/entities/today_games.dart';
import '../providers/home_card_providers.dart';

/// 시즌 홈 맨 위 오늘 날짜. 예: `04.18 (토)`.
class TodayDateLabel extends ConsumerWidget {
  const TodayDateLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = isoDate(ref.watch(clockProvider)());
    return Text(
      monthDayWithWeekday(today),
      style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    );
  }
}

/// 오늘의 경기 (KAN-153 B2~B6). MY팀이 있으면 MY팀 경기와 큰 직관 버튼,
/// 나머지는 펼치기 줄 아래. MY팀이 없으면 모든 경기와 작은 직관 버튼.
class TodayGameSection extends ConsumerWidget {
  const TodayGameSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamesAsync = ref.watch(todayGamesProvider);
    final favorite = ref.watch(favoriteTeamCodeProvider);
    final favoriteTeamCode = favorite.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// 오늘의 경기 + MY팀 바꾸기/고르기 (KAN-152 A4)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '오늘의 경기',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: () => showFavoriteTeamPicker(context),
              child: Text(
                favoriteTeamCode == null ? 'MY팀 고르기' : 'MY팀 바꾸기',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // MY팀 값을 읽기 전에 모든 경기를 그렸다가 바꾸지 않도록 기다린다.
        if (favorite.isLoading && !favorite.hasValue)
          const _LoadingCard()
        else
          gamesAsync.when(
            data: (games) =>
                _TodayGameList(TodayGames.split(games, favoriteTeamCode)),
            loading: () => const _LoadingCard(),
            error: (error, stackTrace) => _GameCardShell(
              child: Text(
                error is AppFailure ? error.message : '경기 정보를 불러오지 못했습니다.',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 오늘의 경기 카드 사이 (디자인 09 세로 간격).
const _cardGap = 12.0;

class _TodayGameList extends ConsumerWidget {
  const _TodayGameList(this.games);

  final TodayGames games;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myTeamCode = games.myTeamCode;
    final expanded = ref.watch(otherGamesExpandedProvider);
    final otherGames = games.otherGames;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (games.myGames.isEmpty)
          _EmptyGameCard(myTeamCode: myTeamCode)
        else
          for (final (index, game) in games.myGames.indexed) ...[
            if (index > 0) const SizedBox(height: _cardGap),
            _GameCard(
              game: game,
              button: games.hasMyTeam
                  ? _AttendButtonSize.large
                  : _AttendButtonSize.small,
              raised: true,
            ),
          ],
        // MY팀 경기가 모두 취소·연기된 날은 카드 아래에 다음 경기를 적는다.
        if (myTeamCode != null &&
            games.myGames.isNotEmpty &&
            games.needsNextGame)
          _NextGameLine(teamCode: myTeamCode, topGap: 14),
        if (otherGames.isNotEmpty) ...[
          const SizedBox(height: _cardGap),
          _ExpandRow(count: otherGames.length, expanded: expanded),
          if (expanded)
            for (final game in otherGames) ...[
              const SizedBox(height: _cardGap),
              _GameCard(
                game: game,
                button: _AttendButtonSize.small,
                raised: false,
              ),
            ],
        ],
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const _GameCardShell(
      child: Center(
        child: CircularProgressIndicator(color: AppColors.textPrimary),
      ),
    );
  }
}

class _GameCardShell extends StatelessWidget {
  const _GameCardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

enum _AttendButtonSize { large, small }

/// 오늘 경기 카드 하나. 끝난 경기는 경기 요약, 나머지는 경기 프리뷰로 간다
/// (KAN-153 B2). [raised]면 한 단계 띄운 색, 펼친 다른 경기는 어두운 색.
class _GameCard extends ConsumerWidget {
  const _GameCard({
    required this.game,
    required this.button,
    required this.raised,
  });

  final Game game;
  final _AttendButtonSize button;
  final bool raised;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final attended = ref.watch(
      attendanceRecordsProvider.select((list) => list.contains(game.id)),
    );
    // 취소·연기 경기는 버튼을 숨기되, 이미 체크한 경기는 뺄 수 있게 남긴다.
    final showButton =
        attended ||
        canAttend(
          gameDate: game.gameDate,
          status: game.status,
          today: isoDate(now),
        );
    final showSmall = showButton && button == _AttendButtonSize.small;
    final showLarge = showButton && button == _AttendButtonSize.large;

    Future<void> onAttend() => toggleAttendance(
      context,
      ref,
      game: AttendanceGame.fromGame(game),
      source: AttendanceSource.home,
    );

    return Material(
      color: raised ? AppColors.surfaceHigh : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: game.isLive ? AppColors.accent : AppColors.line,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          trackHomeCardTap(ref, 'today_game');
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
        },
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    // 작은 직관 버튼과 겹치지 않게 오른쪽을 비운다.
                    padding: EdgeInsets.only(right: showSmall ? 72 : 0),
                    child: _GameMeta(game: game, now: now),
                  ),
                  const SizedBox(height: 12),
                  MatchupRow(
                    homeTeamCode: game.homeTeamCode,
                    homeName: game.homeTeamVisibleName,
                    homeSub: _starter(game.homeStarterPitcher),
                    awayTeamCode: game.awayTeamCode,
                    awayName: game.awayTeamVisibleName,
                    awaySub: _starter(game.awayStarterPitcher),
                    center: game.hasScore
                        ? ScoreText(
                            home: game.homeScore!,
                            away: game.awayScore!,
                          )
                        : const Text(
                            'VS',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                  if (showLarge) ...[
                    const SizedBox(height: 14),
                    _LargeAttendButton(
                      label: attendButtonLabel(game, attended: attended),
                      attended: attended,
                      onPressed: onAttend,
                    ),
                  ],
                ],
              ),
            ),
            if (showSmall)
              // 보이는 버튼은 위 9, 오른쪽 12. 누르는 영역은 위아래로 8씩 넓혀 44.
              Positioned(
                top: 1,
                right: 4,
                child: _SmallAttendButton(
                  attended: attended,
                  onPressed: onAttend,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget? _starter(String? name) {
    if (name == null || name.isEmpty) return null;
    return Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
    );
  }
}

/// 카드 윗줄 (KAN-153 B2, B6, 디자인 09).
/// 예정 `18:30 잠실 · 경기 예정`(시작 시각이 지났으면 ` · 18:00 기준`),
/// 경기 중 `잠실 · ● 5회말 · 20:00 기준`, 끝남 `잠실 · 경기 종료 · 경기 요약 >`.
class _GameMeta extends StatelessWidget {
  const _GameMeta({required this.game, required this.now});

  final Game game;
  final DateTime now;

  static const _muted = TextStyle(color: AppColors.textMuted, fontSize: 12);

  @override
  Widget build(BuildContext context) {
    final place = game.metaPlaceLabel;
    final baseTime = game.baseTimeLabel(now);
    final live = game.isLive;

    final spans = <InlineSpan>[
      if (place.isNotEmpty) TextSpan(text: '$place · '),
      if (live) ...[
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(right: 4),
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
          ),
        ),
        TextSpan(
          text: _statusLabel(game),
          style: const TextStyle(
            color: AppColors.accent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ] else
        TextSpan(text: _statusLabel(game)),
      if (baseTime != null) TextSpan(text: ' · $baseTime'),
      if (game.isFinished) ...[
        const TextSpan(text: ' · '),
        const TextSpan(
          text: '경기 요약',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Icon(
            Icons.chevron_right,
            size: 16,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ];

    return Text.rich(
      TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _muted,
    );
  }

  String _statusLabel(Game game) {
    return switch (game.status) {
      GameStatus.scheduled => '경기 예정',
      GameStatus.inProgress => game.currentInning ?? '진행중',
      GameStatus.finished => '경기 종료',
      GameStatus.cancelled => '경기 취소',
      GameStatus.postponed => '경기 연기',
    };
  }
}

/// MY팀 경기 카드의 폭 전체 직관 버튼 (KAN-153 B5, 디자인 05).
class _LargeAttendButton extends StatelessWidget {
  const _LargeAttendButton({
    required this.label,
    required this.attended,
    required this.onPressed,
  });

  final String label;
  final bool attended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = attended ? AppColors.accent : AppColors.textPrimary;
    return SizedBox(
      height: 44,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          attended ? Icons.check_circle : Icons.add,
          size: 18,
          color: color,
        ),
        label: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: attended ? AppColors.accentSoft : AppColors.surface,
          side: BorderSide(
            color: attended ? AppColors.accent : AppColors.border,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

/// MY팀이 없을 때의 카드와 펼친 다른 경기 카드의 작은 직관 버튼. 카드 높이를
/// 늘리지 않는다 (KAN-153 B5, 리뷰 M1).
class _SmallAttendButton extends StatelessWidget {
  const _SmallAttendButton({required this.attended, required this.onPressed});

  final bool attended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = attended ? AppColors.accent : AppColors.textPrimary;
    return Semantics(
      button: true,
      label: attended ? '직관한 경기예요' : '이 경기 직관',
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('smallAttendButton'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: attended ? AppColors.accentSoft : null,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: attended ? AppColors.accent : AppColors.border,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  attended ? Icons.check_circle : Icons.add,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 4),
                Text(
                  '직관',
                  style: TextStyle(
                    color: color,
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

/// `다른 경기 4개 보기 ⌄` ⇄ `다른 경기 접기 ⌃` (KAN-153 B4).
class _ExpandRow extends ConsumerWidget {
  const _ExpandRow({required this.count, required this.expanded});

  final int count;
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (!expanded) trackHomeCardTap(ref, 'other_games');
          ref.read(otherGamesExpandedProvider.notifier).toggle();
        },
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                expanded ? '다른 경기 접기' : '다른 경기 $count개 보기',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `[다음 경기] 04.21 (화) 18:30 · 문학 · SSG전` 한 줄 (KAN-153 B3). 누르는
/// 동작은 없다. 불러오는 동안 같은 높이로 자리를 잡고, 일정이 없거나
/// 불러오지 못하면 [fallback]을 쓰거나(없으면 줄을 숨긴다).
class _NextGameLine extends ConsumerWidget {
  const _NextGameLine({
    required this.teamCode,
    this.fallback,
    this.topGap = 0,
    this.centered = false,
  });

  final String teamCode;
  final Widget? fallback;
  final double topGap;
  final bool centered;

  static const _height = 22.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nextGameProvider(teamCode));
    if (next.isLoading && !next.hasValue) {
      return SizedBox(height: topGap + _height);
    }
    final game = next.value;
    if (game == null) {
      final fallback = this.fallback;
      return fallback == null
          ? const SizedBox.shrink()
          : Padding(
              padding: EdgeInsets.only(top: topGap),
              child: fallback,
            );
    }

    return Padding(
      padding: EdgeInsets.only(top: topGap),
      child: SizedBox(
        height: _height,
        child: Row(
          mainAxisAlignment: centered
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.retainSoft,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '다음 경기',
                style: TextStyle(
                  color: AppColors.retain,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                game.nextGameLabel(teamCode),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 오늘 볼 경기가 없을 때의 카드. MY팀이 없으면 MY팀을 말하지 않는다
/// (KAN-152 A4). MY팀이 있으면 둘째 줄에 다음 경기를 적는다 (KAN-153 B3).
class _EmptyGameCard extends StatelessWidget {
  const _EmptyGameCard({required this.myTeamCode});

  final String? myTeamCode;

  static const _noSchedule = SizedBox(
    height: 22,
    child: Center(
      child: Text(
        '예정된 경기가 없는 날이에요',
        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final myTeamCode = this.myTeamCode;
    return _GameCardShell(
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceHigh,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sports_baseball,
              color: AppColors.textPrimary,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            myTeamCode != null ? '오늘은 MY팀 경기가 없어요' : '오늘은 경기가 없어요',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (myTeamCode != null)
            _NextGameLine(
              teamCode: myTeamCode,
              fallback: _noSchedule,
              topGap: 6,
              centered: true,
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.pushNamed(GameSummaryScreen.routeName),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surfaceHigh,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                '최근 경기 요약 보기',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
