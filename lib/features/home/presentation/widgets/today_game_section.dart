import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/matchup_row.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';
import '../../../game/domain/entities/game.dart';
import '../../../game/domain/entities/game_status.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../game/presentation/screens/game_preview_screen.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';

class TodayGameSection extends ConsumerWidget {
  const TodayGameSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamesAsync = ref.watch(todayGamesProvider);
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _todayLabel(),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 8),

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
        const SizedBox(height: 16),
        gamesAsync.when(
          data: (games) {
            final visibleGames = favoriteTeamCode == null
                ? games
                : games
                      .where(
                        (game) =>
                            game.homeTeamCode == favoriteTeamCode ||
                            game.awayTeamCode == favoriteTeamCode,
                      )
                      .toList();
            return visibleGames.isEmpty
                ? _EmptyGameCard(hasMyTeam: favoriteTeamCode != null)
                : _GameCard(visibleGames);
          },
          loading: () => const _GameCardShell(
            child: Center(
              child: CircularProgressIndicator(color: AppColors.textPrimary),
            ),
          ),
          error: (error, stackTrace) => _GameCardShell(
            child: Text(
              error is AppFailure ? error.message : '경기 정보를 불러오지 못했습니다.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  String _todayLabel() {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '$month.$day (${weekdays[now.weekday - 1]})';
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

class _GameCard extends StatelessWidget {
  const _GameCard(this.games);

  final List<Game> games;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: games.map((game) {
        final String gameTime = _gameTimeLabel(game);

        final live = game.isLive;

        // 가장 먼저 봐야 할 카드라 surfaceHigh로 한 단계 띄우고, 경기 중이면
        // 초록 테두리를 더한다 (KAN-128 예상도 01).
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            color: AppColors.surfaceHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: live ? AppColors.accent : AppColors.line),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.pushNamed(
                GamePreviewScreen.routeName,
                pathParameters: {'id': game.id},
                extra: game,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _GameMeta(
                      prefix: [
                        if (gameTime.isNotEmpty) gameTime,
                        if ((game.stadium ?? '').isNotEmpty) game.stadium!,
                      ].join(' '),
                      status: _statusLabel(game),
                      live: live,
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
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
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

  String _statusLabel(Game game) {
    return switch (game.status) {
      GameStatus.scheduled => '경기 예정',
      GameStatus.inProgress => game.currentInning ?? '진행중',
      GameStatus.finished => '경기 종료',
      GameStatus.cancelled => '경기 취소',
      GameStatus.postponed => '경기 연기',
    };
  }

  String _gameTimeLabel(Game game) {
    if (game.status != GameStatus.scheduled) {
      return '';
    }

    final kst = game.scheduledAt.toUtc().add(const Duration(hours: 9));
    final hour = kst.hour.toString().padLeft(2, '0');
    final minute = kst.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// `18:30 잠실 · 경기 예정`, 경기 중이면 상태 앞에 초록 점.
class _GameMeta extends StatelessWidget {
  const _GameMeta({
    required this.prefix,
    required this.status,
    required this.live,
  });

  final String prefix;
  final String status;
  final bool live;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return Row(
      children: [
        if (prefix.isNotEmpty) Text('$prefix · ', style: muted),
        if (live) ...[
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: live
                ? const TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  )
                : muted,
          ),
        ),
      ],
    );
  }
}

/// 오늘 볼 경기가 없을 때의 카드. MY팀이 없으면 MY팀을 말하지 않는다 (KAN-152 A4).
class _EmptyGameCard extends StatelessWidget {
  const _EmptyGameCard({required this.hasMyTeam});

  final bool hasMyTeam;

  @override
  Widget build(BuildContext context) {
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
            hasMyTeam ? '오늘은 MY팀 경기가 없어요' : '오늘은 경기가 없어요',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (hasMyTeam) ...[
            const SizedBox(height: 6),
            const Text(
              '예정된 경기가 없는 날이에요',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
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
