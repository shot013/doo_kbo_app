import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../../core/widgets/toggle_chip.dart';
import '../../domain/entities/player_detail.dart';
import '../../domain/entities/player_stat_line.dart';
import '../providers/player_providers.dart';
import '../widgets/monthly_stat_chart.dart';

/// 선수 상세 (KAN-179 B4·B5, 예상도 full/07). 위쪽 면이 그 팀 색이고 이름, 첫
/// 기록(타율·평균자책)을 크게, 나머지 기록을 한 줄 칸으로. 그 아래 월별 그래프
/// 카드와 `상대 기록`(구단별 ⇄ 상대 선수별). 내리면 위쪽 면이 앱바 한 줄
/// (`문현빈  타율 .312`)로 접힌다.
class PlayerDetailScreen extends ConsumerWidget {
  const PlayerDetailScreen({required this.playerId, super.key});

  static const routeName = 'playerDetail';
  static const routePath = '/players/:id';

  final String playerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(playerDetailProvider(playerId));
    return TeamTheme(
      teamCode: detailAsync.value?.teamCode,
      child: detailAsync.when(
        data: (player) => _PlayerDetailView(player: player),
        loading: () => Scaffold(
          appBar: AppBar(),
          body: ListView(
            children: const [
              HeroPanel(child: SizedBox(height: 200)),
              SizedBox(height: 16),
              SkeletonCard(lines: 6),
            ],
          ),
        ),
        error: (error, stackTrace) => Scaffold(
          appBar: AppBar(),
          body: ListView(
            children: [
              const HeroPanel(child: SizedBox.shrink()),
              const SizedBox(height: 16),
              ErrorRetryCard(
                error: error,
                what: '선수 정보',
                onRetry: () => ref.invalidate(playerDetailProvider(playerId)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 스크롤 위치로 위쪽 면이 접혔는지 알아야 해서 ScrollController를 가진다.
/// 접힘 여부는 ValueNotifier로만 알리고 setState는 쓰지 않는다.
class _PlayerDetailView extends ConsumerStatefulWidget {
  const _PlayerDetailView({required this.player});

  final PlayerDetail player;

  @override
  ConsumerState<_PlayerDetailView> createState() => _PlayerDetailViewState();
}

class _PlayerDetailViewState extends ConsumerState<_PlayerDetailView> {
  final _controller = ScrollController();
  final _collapsed = ValueNotifier(false);
  final _heroKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  void _onScroll() {
    // 큰 기록이 앱바 밑으로 들어가면 접힌 것으로 본다.
    final heroHeight = _heroKey.currentContext?.size?.height ?? 300;
    _collapsed.value = _controller.offset > heroHeight - 120;
  }

  @override
  void dispose() {
    _controller.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    final now = ref.watch(clockProvider)();
    final chart = player.monthlyChart(now);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: Navigator.of(context).canPop() ? 0 : null,
        title: ValueListenableBuilder(
          valueListenable: _collapsed,
          builder: (context, collapsed, child) =>
              collapsed ? _CollapsedTitle(player: player) : const SizedBox(),
        ),
        actions: [
          ValueListenableBuilder(
            valueListenable: _collapsed,
            builder: (context, collapsed, child) =>
                collapsed ? const SizedBox.shrink() : child!,
            child: _TeamPill(player: player),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        controller: _controller,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          KeyedSubtree(
            key: _heroKey,
            child: _PlayerHero(player: player, now: now),
          ),
          if (chart != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: MonthlyStatSection(chart: chart),
            ),
          _VsSection(player: player),
        ],
      ),
    );
  }
}

class _CollapsedTitle extends StatelessWidget {
  const _CollapsedTitle({required this.player});

  final PlayerDetail player;

  @override
  Widget build(BuildContext context) {
    final stat = player.collapsedStatText;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: player.name),
          if (stat != null)
            TextSpan(
              text: '  $stat',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
    );
  }
}

/// 앱바 오른쪽 `[로고] 한화` 알약 (누르는 동작 없음).
class _TeamPill extends StatelessWidget {
  const _TeamPill({required this.player});

  final PlayerDetail player;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Container(
      height: 36,
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
      decoration: BoxDecoration(
        color: hero.glass,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: TeamLogo(teamCode: player.teamCode, size: 22),
          ),
          const SizedBox(width: 6),
          Text(
            player.teamVisibleName,
            style: TextStyle(
              color: hero.onHero,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 위쪽 면: 이름, `한화 이글스 · 외야수 · No.51`, `2026 타율`과 큰 값, 나머지 칸.
class _PlayerHero extends StatelessWidget {
  const _PlayerHero({required this.player, required this.now});

  final PlayerDetail player;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final stat = player.heroStat;
    final caption = player.heroStatCaption(now);
    final subStats = player.heroSubStats;
    return HeroPanel(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(player.heroMeta, style: const TextStyle(fontSize: 14)),
                if (stat != null) ...[
                  const SizedBox(height: 14),
                  if (caption != null)
                    Text(caption, style: const TextStyle(fontSize: 13)),
                  Text(
                    stat.displayValue,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (subStats.isNotEmpty) ...[
            const SizedBox(height: 14),
            _SubStatRow(stats: subStats),
          ],
        ],
      ),
    );
  }
}

class _SubStatRow extends StatelessWidget {
  const _SubStatRow({required this.stats});

  final List<PlayerStatLine> stats;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: hero.glass,
        borderRadius: BorderRadius.circular(18),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (final (index, stat) in stats.indexed) ...[
              if (index > 0)
                VerticalDivider(width: 1, thickness: 1, color: hero.glass),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Text(stat.label, style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          stat.displayValue,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: stat.displayValue.length > 5 ? 15 : 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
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

/// `상대 기록`: 구단별과 상대 선수별(타자는 상대 투수별, 투수는 상대 타자별).
/// 둘 다 있으면 나눔 버튼으로 바꿔 보고, 하나만 있으면 그것만 보인다.
class _VsSection extends ConsumerWidget {
  const _VsSection({required this.player});

  final PlayerDetail player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTeams = player.vsTeamStats.isNotEmpty;
    final hasPlayers = player.hasVsPlayerStats;
    if (!hasTeams && !hasPlayers) return const SizedBox.shrink();
    final tab = ref.watch(playerVsTabProvider(player.id));
    final showPlayers = hasPlayers && (!hasTeams || tab == 1);

    final rows = showPlayers
        ? player.isPitcher
              ? [
                  for (final stat in player.vsBatterStats)
                    _VsRow(
                      teamCode: stat.batterTeamCode,
                      title: stat.title,
                      subtitle: stat.subtitle,
                      value: stat.valueText,
                    ),
                ]
              : [
                  for (final stat in player.vsPitcherStats)
                    _VsRow(
                      teamCode: stat.pitcherTeamCode,
                      title: stat.title,
                      subtitle: stat.subtitle,
                      value: stat.valueText,
                    ),
                ]
        : [
            for (final stat in player.vsTeamStats)
              _VsRow(
                teamCode: stat.teamCode,
                title: stat.title,
                subtitle: stat.subtitle,
                value: stat.valueText,
              ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: '상대 기록',
          padding: EdgeInsets.fromLTRB(20, 24, 20, 10),
        ),
        if (hasTeams && hasPlayers)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedTabs(
              labels: ['구단별', player.vsPlayerTabLabel],
              selected: showPlayers ? 1 : 0,
              onSelect: (index) => ref
                  .read(playerVsTabProvider(player.id).notifier)
                  .select(index),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
          child: Text(
            showPlayers ? player.vsPlayerTitle : player.vsTeamTitle,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
        AppListCard(children: rows),
      ],
    );
  }
}

class _VsRow extends StatelessWidget {
  const _VsRow({
    required this.teamCode,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final String teamCode;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            TeamLogo(teamCode: teamCode, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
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
            const SizedBox(width: 8),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
