import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/player_position.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/action_snack_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/recent_form_badge.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/domain/entities/my_team_change.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../player/domain/entities/player_summary.dart';
import '../../../player/presentation/screens/player_detail_screen.dart';
import '../../../standing/domain/entities/standing.dart';
import '../../../standing/presentation/providers/standing_providers.dart';
import '../../domain/entities/team_detail.dart';
import '../../domain/entities/team_summary.dart';
import '../providers/team_providers.dart';

/// 팀 상세 (KAN-179 B4·B8, 예상도 full/05). 화면 전체가 그 팀 색이고(흰 글자
/// 대비가 낮은 한화는 진한 글자), 위쪽 면에 순위·승패·최근 5경기, 아래에
/// 포지션별 선수단. 줄을 누르면 선수 상세.
class TeamDetailScreen extends ConsumerWidget {
  const TeamDetailScreen({required this.teamCode, super.key});

  static const routeName = 'teamDetail';
  static const routePath = '/teams/:code';

  final String teamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TeamTheme(
      teamCode: teamCode,
      child: _TeamDetailScaffold(teamCode: teamCode),
    );
  }
}

class _TeamDetailScaffold extends ConsumerWidget {
  const _TeamDetailScaffold({required this.teamCode});

  final String teamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(teamDetailProvider(teamCode));
    // 표에 없는 시즌과 연승·연패는 순위 응답에서 가져온다. 없으면 숨긴다.
    final standing = ref
        .watch(standingListProvider)
        .value
        ?.where((standing) => standing.teamCode == teamCode)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: detailAsync.maybeWhen(
          data: (detail) => Text(detail.summary.teamName),
          orElse: () => const Text('팀 상세'),
        ),
        actions: [
          _MyTeamButton(teamCode: teamCode),
          const SizedBox(width: 12),
        ],
      ),
      body: detailAsync.when(
        data: (detail) => _TeamDetailBody(detail: detail, standing: standing),
        loading: () => ListView(
          children: const [
            HeroPanel(child: SizedBox(height: 110)),
            SizedBox(height: 16),
            SkeletonCard(lines: 6),
          ],
        ),
        error: (error, stackTrace) => ListView(
          children: [
            const HeroPanel(child: SizedBox.shrink()),
            const SizedBox(height: 16),
            ErrorRetryCard(
              error: error,
              what: '팀 정보',
              onRetry: () => ref.invalidate(teamDetailProvider(teamCode)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 앱바 오른쪽 `MY팀으로 정하기` ⇄ `✓ MY팀`. 기기에 저장되는 MY팀 하나를 정하고
/// 푼다 (KAN-152 A3).
class _MyTeamButton extends ConsumerWidget {
  const _MyTeamButton({required this.teamCode});

  final String teamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = HeroColors.of(context);
    final myTeamAsync = ref.watch(favoriteTeamCodeProvider);
    final myTeamCode = myTeamAsync.value;
    final isMyTeam = myTeamCode == teamCode;
    final radius = BorderRadius.circular(18);
    return Material(
      color: hero.glass,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        // 기기의 MY팀 값을 읽기 전에는 이전 팀을 몰라 되돌리기가 틀어지므로 막는다.
        onTap: myTeamAsync.hasValue
            ? () => _toggleMyTeam(context, ref, myTeamCode)
            : null,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isMyTeam) ...[
                Icon(Icons.check_rounded, size: 18, color: hero.onHero),
                const SizedBox(width: 4),
              ],
              Text(
                isMyTeam ? 'MY팀' : 'MY팀으로 정하기',
                style: TextStyle(
                  color: hero.onHero,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleMyTeam(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final notifier = ref.read(favoriteTeamCodeProvider.notifier);
    final change = MyTeamChange(
      previous: current,
      next: current == teamCode ? null : teamCode,
    );
    await notifier.select(change.next);
    if (!context.mounted) return;
    // select는 저장에 실패하면 state를 AsyncError로 두고 정상 반환한다.
    if (ref.read(favoriteTeamCodeProvider).hasError) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('MY팀을 저장하지 못했어요')));
      return;
    }
    showActionSnackBar(
      context,
      message: change.message,
      actionLabel: '되돌리기',
      onAction: () => unawaited(notifier.select(change.previous)),
    );
  }
}

class _TeamDetailBody extends StatelessWidget {
  const _TeamDetailBody({required this.detail, required this.standing});

  final TeamDetail detail;
  final Standing? standing;

  @override
  Widget build(BuildContext context) {
    final rosterByPosition = <PlayerPosition, List<PlayerSummary>>{
      for (final position in PlayerPosition.values)
        position: detail.roster.where((p) => p.position == position).toList(),
    };

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _TeamHero(detail: detail, standing: standing),
        SectionHeader(title: '선수단', trailing: '${detail.roster.length}명'),
        for (final position in PlayerPosition.values)
          if (rosterByPosition[position]!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
              child: Text(
                position.displayName,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AppListCard(
              children: [
                for (final player in rosterByPosition[position]!)
                  _RosterRow(player: player),
              ],
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

/// 위쪽 면: 로고, 시즌, `4위 74승 68패`, 최근 5경기 칸과 오른쪽 연승·연패.
class _TeamHero extends StatelessWidget {
  const _TeamHero({required this.detail, required this.standing});

  final TeamDetail detail;
  final Standing? standing;

  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    final season = standing?.seasonTitle;
    final streak = standing?.ongoingStreakLabel;
    final large = isLargeText(context);
    return HeroPanel(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 구단 로고는 팀 색 위에서도 보이게 흰 원 위에 둔다 (예상도 full/06).
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: TeamLogo(teamCode: summary.teamCode, size: 46),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (season != null)
                      Text(season, style: const TextStyle(fontSize: 15)),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: summary.rankLabel,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          TextSpan(
                            text: ' ${summary.winLossText}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(height: 1.15),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (summary.recentForm.isNotEmpty || streak != null) ...[
            const SizedBox(height: 14),
            // 글자 크게에서는 한 줄에 다 들어가지 않아 연승·연패를 아랫줄로 내린다.
            if (large) ...[
              if (summary.recentForm.isNotEmpty) _RecentForm(summary: summary),
              if (streak != null) ...[
                const SizedBox(height: 8),
                _StreakText(streak),
              ],
            ] else
              Row(
                children: [
                  if (summary.recentForm.isNotEmpty)
                    _RecentForm(summary: summary),
                  const Spacer(),
                  if (streak != null) _StreakText(streak),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// `최근 5경기 [승][패]…`.
class _RecentForm extends StatelessWidget {
  const _RecentForm({required this.summary});

  final TeamSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('최근 5경기', style: TextStyle(fontSize: 13)),
        for (final result in summary.recentForm) ...[
          const SizedBox(width: 8),
          RecentFormBadge(result: result, size: 26, onHero: true),
        ],
      ],
    );
  }
}

class _StreakText extends StatelessWidget {
  const _StreakText(this.streak);

  final String streak;

  @override
  Widget build(BuildContext context) {
    return Text(
      streak,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    );
  }
}

/// 선수단 한 줄: 등번호, 이름, 화살표. 누르면 선수 상세.
class _RosterRow extends StatelessWidget {
  const _RosterRow({required this.player});

  final PlayerSummary player;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.pushNamed(
        PlayerDetailScreen.routeName,
        pathParameters: {'id': player.id},
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${player.backNumber}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                player.name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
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
    );
  }
}
