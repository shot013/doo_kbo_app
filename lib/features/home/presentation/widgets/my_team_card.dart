import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/recent_form_badge.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';
import '../../../standing/domain/entities/standing.dart';
import '../../../standing/presentation/providers/standing_providers.dart';
import '../../../team/presentation/providers/team_providers.dart';
import '../../../team/presentation/screens/team_detail_screen.dart';
import '../providers/home_card_providers.dart';

/// 시즌 홈 맨 위 자리 (KAN-153 B1, B8, 디자인 01·04·06). MY팀이 있으면 MY팀
/// 카드, 없으면 권유 카드. 보일 것이 없으면 자리를 차지하지 않는다.
class MyTeamSlot extends ConsumerWidget {
  const MyTeamSlot({super.key});

  /// MY팀 카드 → 오늘의 경기 제목 (디자인 09 세로 간격).
  static const _gapBelow = 20.0;

  /// 순위를 불러오는 동안 같은 높이의 빈 카드로 자리를 잡는다.
  static const placeholderHeight = 128.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(favoriteTeamCodeProvider);
    // 기기에서 MY팀 값을 읽는 동안이나 읽지 못했을 때는 아무것도 보이지 않는다.
    if (!favorite.hasValue) return const SizedBox.shrink();
    final teamCode = favorite.value;

    if (teamCode == null) {
      final dismissed = ref.watch(myTeamPromptDismissedProvider).value;
      if (dismissed != false) return const SizedBox.shrink();
      return const Padding(
        padding: EdgeInsets.only(bottom: _gapBelow),
        child: MyTeamPromptCard(),
      );
    }

    // 최근 5경기는 팀 목록에 있다. 순위와 함께 받도록 먼저 구독한다.
    final teams = ref.watch(teamListProvider);
    return ref
        .watch(standingListProvider)
        .when(
          loading: () => Padding(
            padding: const EdgeInsets.only(bottom: _gapBelow),
            child: Container(
              key: const ValueKey('myTeamCardPlaceholder'),
              height: placeholderHeight,
              decoration: _cardDecoration,
            ),
          ),
          // 순위를 불러오지 못하면 카드를 숨긴다. 오늘의 경기는 그대로 보인다.
          error: (error, stackTrace) => const SizedBox.shrink(),
          data: (standings) {
            final standing = standings
                .where((standing) => standing.teamCode == teamCode)
                .firstOrNull;
            if (standing == null) return const SizedBox.shrink();
            final recentForm =
                teams.value
                    ?.where((team) => team.teamCode == teamCode)
                    .firstOrNull
                    ?.recentForm ??
                const <String>[];
            return Padding(
              padding: const EdgeInsets.only(bottom: _gapBelow),
              child: MyTeamCard(standing: standing, recentForm: recentForm),
            );
          },
        );
  }
}

final _cardDecoration = BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.line),
);

/// MY팀 순위, 게임차, 연승·연패, 최근 5경기. 누르면 팀 화면. 없는 값은 자리를
/// 비우지 않고 뺀다 (디자인 06 ③).
class MyTeamCard extends ConsumerWidget {
  const MyTeamCard({
    required this.standing,
    required this.recentForm,
    super.key,
  });

  final Standing standing;

  /// 서버 순서 그대로 (오래된 경기부터, 오른쪽이 가장 최근).
  final List<String> recentForm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamesBehind = standing.gamesBehindLabel;
    final streak = standing.streakLabel;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          trackHomeCardTap(ref, 'my_team');
          context.pushNamed(
            TeamDetailScreen.routeName,
            pathParameters: {'code': standing.teamCode},
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TeamLogo(teamCode: standing.teamCode, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          standing.teamName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (gamesBehind != null || streak != null) ...[
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              children: [
                                if (gamesBehind != null)
                                  TextSpan(text: gamesBehind),
                                if (gamesBehind != null && streak != null)
                                  const TextSpan(text: ' · '),
                                if (streak != null)
                                  TextSpan(
                                    text: streak,
                                    style: standing.isWinStreak
                                        ? const TextStyle(
                                            color: AppColors.accent,
                                            fontWeight: FontWeight.w700,
                                          )
                                        : null,
                                  ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${standing.rank}위',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 24,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              if (recentForm.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text(
                      '최근 5경기',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 10),
                    for (final (index, result) in recentForm.indexed) ...[
                      if (index > 0) const SizedBox(width: 6),
                      RecentFormBadge(result: result, size: 26),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// MY팀이 없을 때 맨 위 권유 카드 (KAN-153 B8). 시트를 저절로 띄우지 않고,
/// 닫으면 다시 보이지 않는다.
class MyTeamPromptCard extends ConsumerWidget {
  const MyTeamPromptCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.star_rounded,
                  size: 24,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '응원하는 팀이 있나요?',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'MY팀을 고르면 우리 팀 순위와 경기를 맨 위에서 보여 드려요',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // 누르는 영역은 48로 두고, 아이콘은 카드 모서리 쪽으로 붙인다.
              Transform.translate(
                offset: const Offset(12, -12),
                child: IconButton(
                  tooltip: '닫기',
                  onPressed: () => unawaited(
                    ref.read(myTeamPromptDismissedProvider.notifier).dismiss(),
                  ),
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.close,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                trackHomeCardTap(ref, 'pick_team');
                showFavoriteTeamPicker(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'MY팀 고르기',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
