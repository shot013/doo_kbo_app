import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../team/domain/entities/team_summary.dart';
import '../../../team/presentation/providers/team_providers.dart';
import '../providers/favorite_team_providers.dart';

/// MY팀을 고르는 bottom sheet. 팀을 탭하면 바로 저장하고 닫힌다.
///
/// `MainShell`이 탭마다 독립된 Navigator를 쓰는 `StatefulShellRoute`라서,
/// `useRootNavigator: true` 없이 열면 이 시트가 탭 내부 Navigator에 붙어
/// 바깥 Scaffold의 하단 내비게이션 바보다 아래 레이어에 그려진다.
Future<void> showFavoriteTeamPicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
    ),
    builder: (context) => const _FavoriteTeamPickerSheet(),
  );
}

class _FavoriteTeamPickerSheet extends ConsumerWidget {
  const _FavoriteTeamPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(teamListProvider);
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MY팀',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '누르면 바로 바뀌어요',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '닫기',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            teamsAsync.when(
              data: (teams) => _TeamGrid(
                teams: sortedForMyTeamPick(teams, (t) => t.teamCode),
                favoriteTeamCode: favoriteTeamCode,
              ),
              loading: () => const SkeletonBox(height: 180),
              error: (error, stackTrace) => ErrorRetryCard(
                error: error,
                what: '팀 목록',
                margin: EdgeInsets.zero,
                onRetry: () => ref.invalidate(teamListProvider),
              ),
            ),
            if (favoriteTeamCode != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  await ref
                      .read(favoriteTeamCodeProvider.notifier)
                      .select(null);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                child: const Text(
                  'MY팀 해제',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TeamGrid extends ConsumerWidget {
  const _TeamGrid({required this.teams, required this.favoriteTeamCode});

  final List<TeamSummary> teams;
  final String? favoriteTeamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final large = isLargeText(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: teams.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        // 로고 + 팀 이름이 정사각형 칸에는 넘친다(KAN-152 QA). 글자 크게면
        // 이름 줄이 커지므로 더 길게 잡는다.
        childAspectRatio: large ? 0.66 : 0.8,
      ),
      itemBuilder: (context, index) {
        final team = teams[index];
        return _TeamCell(
          team: team,
          selected: team.teamCode == favoriteTeamCode,
          onTap: () async {
            await ref
                .read(favoriteTeamCodeProvider.notifier)
                .select(team.teamCode);
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
        );
      },
    );
  }
}

class _TeamCell extends StatelessWidget {
  const _TeamCell({
    required this.team,
    required this.selected,
    required this.onTap,
  });

  final TeamSummary team;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 고른 칸은 그 팀 색(시트가 열린 화면의 MY팀 색과 같다).
    final hero = HeroColors.of(context);
    final radius = BorderRadius.circular(AppRadius.button);
    return Semantics(
      button: true,
      selected: selected,
      label: team.teamVisibleName,
      excludeSemantics: true,
      child: Material(
        color: selected ? hero.soft : AppColors.track,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(color: hero.hero, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: TeamLogo(teamCode: team.teamCode, size: 32),
              ),
              const SizedBox(height: 6),
              Text(
                team.teamVisibleName,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  color: selected ? hero.onSoft : AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
