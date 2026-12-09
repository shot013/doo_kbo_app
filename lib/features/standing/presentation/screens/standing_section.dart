import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../team/presentation/screens/team_detail_screen.dart';
import '../providers/standing_providers.dart';
import '../widgets/standing_table.dart';

class StandingSection extends ConsumerWidget {
  const StandingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standingsAsync = ref.watch(standingListProvider);
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StandingHeader(
            seasonYear: standingsAsync.hasError
                ? null
                : standingsAsync.value?.firstOrNull?.seasonYear,
          ),
          const SizedBox(height: 8),
          standingsAsync.when(
            data: (standings) => Column(
              children: [
                AppCard(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  child: StandingTable(
                    standings: standings,
                    favoriteTeamCode: favoriteTeamCode,
                    onTeamTap: (teamCode) => context.pushNamed(
                      TeamDetailScreen.routeName,
                      pathParameters: {'code': teamCode},
                    ),
                  ),
                ),
                if (standings.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    '팀을 누르면 팀 기록과 선수 명단을 볼 수 있어요',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.textPrimary),
              ),
            ),
            error: (error, stackTrace) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  error is AppFailure ? error.message : '순위 정보를 불러오지 못했습니다.',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            ),
          ),
          const BottomNavSpacer(),
        ],
      ),
    );
  }
}

/// 순위 제목과 오른쪽 위 시즌 글씨. 연도는 서버 순위 응답의 시즌 연도이고,
/// 순위가 비었거나 불러오지 못하면 숨긴다 (KAN-152 A2).
class _StandingHeader extends StatelessWidget {
  const _StandingHeader({required this.seasonYear});

  final int? seasonYear;

  @override
  Widget build(BuildContext context) {
    final seasonYear = this.seasonYear;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          '순위',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        Row(
          children: [
            if (seasonYear != null) ...[
              _DropdownLabel('$seasonYear'),
              const SizedBox(width: 4),
            ],
            const _DropdownLabel('정규시즌'),
          ],
        ),
      ],
    );
  }
}

class _DropdownLabel extends StatelessWidget {
  const _DropdownLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      ],
    );
  }
}
