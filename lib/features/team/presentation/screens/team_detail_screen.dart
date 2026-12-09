import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/player_position.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/action_snack_bar.dart';
import '../../../../core/widgets/player_list_row.dart';
import '../../../../core/widgets/recent_form_badge.dart';
import '../../../favorite_team/domain/entities/my_team_change.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../player/domain/entities/player_summary.dart';
import '../../../player/presentation/screens/player_detail_screen.dart';
import '../../domain/entities/team_detail.dart';
import '../providers/team_providers.dart';

class TeamDetailScreen extends ConsumerWidget {
  const TeamDetailScreen({required this.teamCode, super.key});

  static const routeName = 'teamDetail';
  static const routePath = '/teams/:code';

  final String teamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(teamDetailProvider(teamCode));
    final myTeamAsync = ref.watch(favoriteTeamCodeProvider);
    final myTeamCode = myTeamAsync.value;
    final isMyTeam = myTeamCode == teamCode;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: detailAsync.maybeWhen(
          data: (detail) => Text(detail.summary.teamName),
          orElse: () => const Text('팀 상세'),
        ),
        actions: [
          // 별 버튼은 기기에 저장되는 MY팀 하나를 정하고 푼다 (KAN-152 A3).
          TextButton.icon(
            // 기기의 MY팀 값을 읽기 전에는 이전 팀을 몰라 되돌리기가 틀어지므로 막는다.
            onPressed: myTeamAsync.hasValue
                ? () => _toggleMyTeam(context, ref, myTeamCode)
                : null,
            icon: Icon(
              isMyTeam ? Icons.star : Icons.star_border,
              color: isMyTeam ? AppColors.accent : AppColors.textPrimary,
              size: 20,
            ),
            label: Text(
              isMyTeam ? 'MY팀' : 'MY팀으로 정하기',
              style: TextStyle(
                color: isMyTeam ? AppColors.accent : AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: detailAsync.when(
          data: (detail) => _TeamDetailBody(detail: detail),
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.textPrimary),
          ),
          error: (error, stackTrace) => Center(
            child: Text(
              error is AppFailure ? error.message : '팀 정보를 불러오지 못했습니다.',
              style: const TextStyle(color: AppColors.textMuted),
            ),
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
        ..showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceHigh,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'MY팀을 저장하지 못했어요',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
            ),
          ),
        );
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
  const _TeamDetailBody({required this.detail});

  final TeamDetail detail;

  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    final rosterByPosition = <PlayerPosition, List<PlayerSummary>>{
      for (final position in PlayerPosition.values)
        position: detail.roster.where((p) => p.position == position).toList(),
    };

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '현재 ${summary.rank}위 · ${summary.wins}승 ${summary.losses}패',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '최근 5경기',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final result in summary.recentForm) ...[
                    RecentFormBadge(result: result),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          '선수단',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        for (final position in PlayerPosition.values) ...[
          if (rosterByPosition[position]!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              position.displayName,
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            for (final player in rosterByPosition[position]!)
              PlayerListRow(
                name: player.name,
                teamCode: player.teamCode,
                position: player.position,
                backNumber: player.backNumber,
                trailingText: '기록 보기',
                onTap: () => context.pushNamed(
                  PlayerDetailScreen.routeName,
                  pathParameters: {'id': player.id},
                ),
              ),
          ],
        ],
      ],
    );
  }
}
