import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../team/presentation/screens/team_detail_screen.dart';
import '../../domain/entities/standing.dart';
import '../providers/standing_providers.dart';
import '../widgets/standing_table.dart';

/// 순위 탭 (KAN-179 B6, 예상도 full/05). 위쪽 면에 제목과 시즌, MY팀이 있으면
/// 표에 없는 연승·최근 10경기 한 줄. 그 아래 순위표 카드. 안내 문구는 없앴다(A4).
class StandingSection extends ConsumerWidget {
  const StandingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standingsAsync = ref.watch(standingListProvider);
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final standings = standingsAsync.hasError
        ? const <Standing>[]
        : standingsAsync.value ?? const <Standing>[];
    final myStanding = standings
        .where((standing) => standing.teamCode == favoriteTeamCode)
        .firstOrNull;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HeroPanel(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TitleRow(season: standings.firstOrNull?.seasonTitle),
              if (myStanding != null) ...[
                const SizedBox(height: 10),
                _MyTeamLine(standing: myStanding),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        standingsAsync.when(
          data: (standings) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppCard(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: StandingTable(
                standings: standings,
                favoriteTeamCode: favoriteTeamCode,
                onTeamTap: (teamCode) => context.pushNamed(
                  TeamDetailScreen.routeName,
                  pathParameters: {'code': teamCode},
                ),
              ),
            ),
          ),
          loading: () => const SkeletonCard(lines: 8),
          error: (error, stackTrace) => ErrorRetryCard(
            error: error,
            what: '순위',
            onRetry: () => ref.invalidate(standingListProvider),
          ),
        ),
        const BottomNavSpacer(),
      ],
    );
  }
}

/// `순위` 제목과 오른쪽 시즌 표시. 시즌은 서버 순위 응답의 연도이고, 순위가
/// 비었거나 불러오지 못하면 숨긴다 (KAN-152 A2). 시즌을 바꾸는 기능은 없어
/// 누르는 동작 없이 보이기만 한다.
class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.season});

  final String? season;

  @override
  Widget build(BuildContext context) {
    final season = this.season;
    return Row(
      children: [
        const Expanded(
          child: Text(
            '순위',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
        ),
        if (season != null)
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: HeroColors.of(context).glass,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Text(
              season,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

/// `[로고] MY팀 LG  2승 중 · 최근 10경기 7승 3패`. 글자 크게에서는 `MY팀`을 빼고
/// 두 줄까지 쓴다 (예상도 standingsLarge).
class _MyTeamLine extends StatelessWidget {
  const _MyTeamLine({required this.standing});

  final Standing standing;

  @override
  Widget build(BuildContext context) {
    final line = standing.standingsHeroLine;
    final large = isLargeText(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TeamLogo(teamCode: standing.teamCode, size: 24),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: large ? standing.teamVisibleName : standing.myTeamTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (line != null) TextSpan(text: '  $line'),
              ],
            ),
            maxLines: large ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15),
          ),
        ),
      ],
    );
  }
}
