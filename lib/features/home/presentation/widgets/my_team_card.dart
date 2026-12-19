import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/recent_form_badge.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../standing/domain/entities/standing.dart';
import '../../../standing/presentation/providers/standing_providers.dart';
import '../../../team/presentation/providers/team_providers.dart';
import '../../../team/presentation/screens/team_detail_screen.dart';
import '../providers/home_card_providers.dart';

/// 시즌 홈 위쪽 면 안의 글 (KAN-179 B1, 예상도 full/01).
/// MY팀이 있으면 `LG 트윈스 2위`, `1.5경기 차 · 2연승`, 최근 5경기. 누르면 팀 화면.
/// MY팀이 없으면 `오늘 경기 5`.
class SeasonHeroHeader extends ConsumerWidget {
  const SeasonHeroHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = isoDate(ref.watch(clockProvider)());
    final myTeam = ref.watch(favoriteTeamCodeProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(monthDayWithWeekday(today), style: const TextStyle(fontSize: 14)),
        const SizedBox(height: 2),
        if (myTeam == null)
          _TodayCountTitle(count: ref.watch(todayGamesProvider).value?.length)
        else
          _MyTeamStatus(teamCode: myTeam),
      ],
    );
  }
}

class _TodayCountTitle extends StatelessWidget {
  const _TodayCountTitle({required this.count});

  final int? count;

  @override
  Widget build(BuildContext context) {
    return Text(
      count == null ? '오늘 경기' : '오늘 경기 $count',
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.3,
      ),
    );
  }
}

/// MY팀 순위와 흐름. 순위를 불러오지 못했거나 순위표에 없으면 팀 이름만.
class _MyTeamStatus extends ConsumerWidget {
  const _MyTeamStatus({required this.teamCode});

  final String teamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 최근 5경기는 팀 목록에 있다. 순위와 함께 받도록 먼저 구독한다.
    final teams = ref.watch(teamListProvider);
    final standing = ref
        .watch(standingListProvider)
        .value
        ?.where((standing) => standing.teamCode == teamCode)
        .firstOrNull;
    final recentForm =
        teams.value
            ?.where((team) => team.teamCode == teamCode)
            .firstOrNull
            ?.recentForm ??
        const <String>[];
    final fullName = standing?.teamName ?? _fullName(teamCode);
    // 글자를 크게 키운 기기에서는 짧은 이름을 쓰고 최근 5경기를 아랫줄로 보낸다
    // (리뷰 2차 N1).
    final large = isLargeText(context);
    final name = large ? kboTeamVisibleName(teamCode) : fullName;

    final sub = standing == null ? null : _subLine(standing);
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: name,
            children: [
              if (standing != null)
                TextSpan(
                  text: ' ${standing.rank}위',
                  style: const TextStyle(fontSize: 30),
                ),
            ],
          ),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.25,
          ),
        ),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 14)),
        ],
      ],
    );
    final badges = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, result) in recentForm.indexed) ...[
          if (index > 0) const SizedBox(width: 4),
          RecentFormBadge(result: result, size: 24, onHero: true),
        ],
      ],
    );

    return Semantics(
      button: standing != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: standing == null
            ? null
            : () {
                trackHomeCardTap(ref, 'my_team');
                context.pushNamed(
                  TeamDetailScreen.routeName,
                  pathParameters: {'code': teamCode},
                );
              },
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            runSpacing: 8,
            spacing: 12,
            children: [
              title,
              if (recentForm.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: badges,
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String? _subLine(Standing standing) {
    final parts = [
      standing.gamesBehindShortLabel,
      standing.streakLabel,
    ].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String _fullName(String code) {
    for (final team in kKboTeams) {
      if (team.code == code) return team.name;
    }
    return code;
  }
}

/// MY팀이 없을 때 위쪽 면에 겹치는 카드: 10개 팀을 바로 누르는 칸(A3). 닫으면
/// 다시 보이지 않고 앱바 "MY팀 고르기"만 남는다.
class MyTeamPickCard extends ConsumerWidget {
  const MyTeamPickCard({super.key});

  static const title = '응원하는 팀을 골라 주세요';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.list.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '순위와 우리 팀 경기가 맨 위에 와요',
                      style: AppText.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              // 누르는 영역은 48로 두고, 아이콘은 카드 모서리 쪽으로 붙인다.
              Transform.translate(
                offset: const Offset(4, -12),
                child: IconButton(
                  tooltip: '닫기',
                  onPressed: () => unawaited(
                    ref.read(myTeamPromptDismissedProvider.notifier).dismiss(),
                  ),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 22,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 4,
              childAspectRatio: 0.92,
              children: [
                for (final code in kMyTeamPickOrder)
                  _PickTeamCell(teamCode: code),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickTeamCell extends ConsumerWidget {
  const _PickTeamCell({required this.teamCode});

  final String teamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = kboTeamVisibleName(teamCode);
    return Semantics(
      button: true,
      label: '$name MY팀으로',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        onTap: () {
          trackHomeCardTap(ref, 'pick_team');
          unawaited(
            ref.read(favoriteTeamCodeProvider.notifier).select(teamCode),
          );
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TeamLogo(teamCode: teamCode, size: 40),
            const SizedBox(height: 4),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
