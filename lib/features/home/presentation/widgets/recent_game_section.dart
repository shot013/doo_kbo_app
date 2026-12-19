import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../game_summary/presentation/screens/game_summary_screen.dart';
import '../../domain/entities/recent_results_order.dart';
import '../providers/home_card_providers.dart';

/// 시즌 홈 맨 아래 가장 최근 경기일의 결과 (KAN-179, 예상도 full/01 "어제 결과").
/// 결과가 어제 경기면 제목이 "어제 결과", 그보다 앞이면 "최근 경기 결과".
/// MY팀 경기가 맨 위 (KAN-153 B7). 줄을 누르면 그 경기의 경기 요약.
class RecentGameSection extends ConsumerWidget {
  const RecentGameSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(recentGameResultsProvider);
    final myTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final today = ref.watch(clockProvider)();
    final games = resultsAsync.value;
    final date = games == null || games.isEmpty ? null : games.first.gameDate;

    return Column(
      children: [
        SectionHeader(
          title: recentResultsTitle(date, today: today),
          trailing: date == null ? null : monthDayWithWeekday(date),
        ),
        resultsAsync.when(
          data: (games) => games.isEmpty
              ? const EmptyStateCard(title: '최근 끝난 경기가 없어요')
              : AppListCard(
                  children: [
                    for (final game in myTeamResultsFirst(games, myTeamCode))
                      _RecentGameRow(game: game),
                  ],
                ),
          loading: () => const SkeletonCard(),
          error: (error, stackTrace) => ErrorRetryCard(
            error: error,
            what: '최근 경기',
            onRetry: () => ref.invalidate(recentGameResultsProvider),
          ),
        ),
      ],
    );
  }
}

/// 결과 날짜가 [today]의 어제면 "어제 결과", 아니면 "최근 경기 결과".
String recentResultsTitle(String? gameDate, {required DateTime today}) {
  final yesterday = isoDate(today.subtract(const Duration(days: 1)));
  return gameDate == yesterday ? '어제 결과' : '최근 경기 결과';
}

/// `[이긴 팀 로고] 두산 3 : 5 LG / 승 임찬규 · 패 곽빈 · 세 유영찬 >`.
class _RecentGameRow extends ConsumerWidget {
  const _RecentGameRow({required this.game});

  final GameResult game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decisions = game.decisionsLabel;
    return InkWell(
      // 종료된 경기라 프리뷰 대신 그 경기를 선택한 경기 요약을 연다 (KAN-5).
      onTap: () {
        trackHomeCardTap(ref, 'recent_result');
        context.pushNamed(
          GameSummaryScreen.routeName,
          queryParameters: {'gameId': game.gameId},
        );
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: [
              TeamLogo(
                teamCode: game.winnerTeamCode ?? game.homeTeamCode,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.scoreLineLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (decisions.isNotEmpty)
                      Text(
                        decisions,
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
              const Icon(
                Icons.chevron_right_rounded,
                size: 24,
                color: AppColors.textFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
