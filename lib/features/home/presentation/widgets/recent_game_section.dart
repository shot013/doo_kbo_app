import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/matchup_row.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/domain/entities/best_performer.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../../game/domain/entities/pitcher_decision.dart';
import '../../../game/domain/entities/pitcher_decision_type.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';
import '../../domain/entities/recent_results_order.dart';
import '../providers/home_card_providers.dart';

class RecentGameSection extends ConsumerWidget {
  const RecentGameSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(recentGameResultsProvider);
    final games = resultsAsync.value ?? const [];
    final myTeamCode = ref.watch(favoriteTeamCodeProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Expanded(
              child: Text(
                '최근 경기 결과',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (games.isNotEmpty)
              Text(
                monthDayWithWeekday(games.first.gameDate),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        resultsAsync.when(
          data: (games) => games.isEmpty
              ? const _RecentGameCardShell(
                  child: Text(
                    '최근 종료된 경기가 없습니다',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                  ),
                )
              : Column(
                  children: myTeamResultsFirst(games, myTeamCode)
                      .map(
                        (game) => Column(
                          children: [
                            _RecentGameCard(game: game),
                            const SizedBox(height: 10),
                          ],
                        ),
                      )
                      .toList(),
                ),
          loading: () => const _RecentGameCardShell(
            child: Center(
              child: CircularProgressIndicator(color: AppColors.textPrimary),
            ),
          ),
          error: (error, stackTrace) => _RecentGameCardShell(
            child: Text(
              error is AppFailure ? error.message : '최근 경기 정보를 불러오지 못했습니다.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentGameCardShell extends StatelessWidget {
  const _RecentGameCardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _RecentGameCard extends ConsumerWidget {
  const _RecentGameCard({required this.game});

  final GameResult game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      // 종료된 경기라 프리뷰 대신 그 경기를 선택한 경기 요약을 연다 (KAN-5).
      onTap: () {
        trackHomeCardTap(ref, 'recent_result');
        context.pushNamed(
          GameSummaryScreen.routeName,
          queryParameters: {'gameId': game.gameId},
        );
      },
      child: _RecentGameCardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MatchupRow(
              homeTeamCode: game.homeTeamCode,
              homeName: game.homeTeamVisibleName,
              homeSub: _decisions(game.getPitchersByTeam(game.homeTeamCode)),
              awayTeamCode: game.awayTeamCode,
              awayName: game.awayTeamVisibleName,
              awaySub: _decisions(game.getPitchersByTeam(game.awayTeamCode)),
              center: ScoreText(home: game.homeScore, away: game.awayScore),
            ),
            if (game.bestPerformer != null) ...[
              const SizedBox(height: 12),
              _BestPerformerRow(bestPerformer: game.bestPerformer!),
            ],
          ],
        ),
      ),
    );
  }
}

Widget? _decisions(List<PitcherDecision> pitchers) =>
    pitchers.isEmpty ? null : _PitcherDecisionsRow(pitchers: pitchers);

class _PitcherDecisionsRow extends StatelessWidget {
  const _PitcherDecisionsRow({required this.pitchers});

  final List<PitcherDecision> pitchers;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      children: pitchers
          .map(
            (pitcher) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _decisionLabel(pitcher.decision),
                  style: TextStyle(
                    color: _decisionColor(pitcher.decision),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  pitcher.playerName,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  String _decisionLabel(PitcherDecisionType decision) {
    return switch (decision) {
      PitcherDecisionType.win => '승',
      PitcherDecisionType.loss => '패',
      PitcherDecisionType.save => '세',
      PitcherDecisionType.hold => '홀',
    };
  }

  Color _decisionColor(PitcherDecisionType decision) {
    return switch (decision) {
      PitcherDecisionType.win => AppColors.accent,
      PitcherDecisionType.loss => AppColors.textMuted,
      PitcherDecisionType.save => AppColors.info,
      PitcherDecisionType.hold => AppColors.info,
    };
  }
}

class _BestPerformerRow extends StatelessWidget {
  const _BestPerformerRow({required this.bestPerformer});

  final BestPerformer bestPerformer;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            '베스트 활약',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ),
        const SizedBox(width: 10),
        TeamLogo(teamCode: bestPerformer.teamCode, size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${bestPerformer.playerName} · ${bestPerformer.line}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.0,
            ),
          ),
        ),
      ],
    );
  }
}
