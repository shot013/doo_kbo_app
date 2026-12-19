import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../../core/widgets/toggle_chip.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../domain/entities/player_movement.dart';
import '../../domain/entities/player_movements.dart';
import '../providers/player_movement_providers.dart';
import '../widgets/movement_row.dart';

/// 전력 보강 현황 (정책서 5.10, 킥오프 1605672·2031617 3장, KAN-179 예상도
/// stove-*). 위쪽 면에 구단 칩과 요약, 아래에 종류 칩과 묶음별 목록 카드.
/// 위쪽 면은 고른 구단 색이고, 전체면 MY팀 색이다.
class PlayerMovementsScreen extends ConsumerWidget {
  const PlayerMovementsScreen({this.initialTeamCode, super.key});

  static const routeName = 'playerMovements';
  static const routePath = '/player-movements';

  /// 처음 고를 구단. null이면 전체.
  final String? initialTeamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(playerMovementsProvider);
    final selected = ref.watch(selectedMovementTeamProvider(initialTeamCode));
    final favorite = ref.watch(favoriteTeamCodeProvider).value;

    return TeamTheme(
      teamCode: selected ?? favorite,
      child: Scaffold(
        appBar: AppBar(title: const Text('전력 보강 현황')),
        body: movements.when(
          data: (data) => _Body(
            data: data,
            selected: selected,
            favorite: favorite,
            initialTeamCode: initialTeamCode,
          ),
          loading: () => const _Loading(),
          error: (error, stackTrace) => ListView(
            padding: const EdgeInsets.only(top: 16),
            children: [
              ErrorRetryCard(
                error: error,
                what: '전력 보강 현황',
                onRetry: () => ref.invalidate(playerMovementsProvider),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        HeroPanel(child: SizedBox(height: 96)),
        SizedBox(height: 16),
        SkeletonCard(lines: 6),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.data,
    required this.selected,
    required this.favorite,
    required this.initialTeamCode,
  });

  final PlayerMovements data;
  final String? selected;
  final String? favorite;
  final String? initialTeamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(selectedMovementKindProvider);
    final teamNotifier = ref.read(
      selectedMovementTeamProvider(initialTeamCode).notifier,
    );
    final selected = this.selected;
    final team = selected == null ? null : data.team(selected);
    final recent = data.recentLeague(movementToday(ref));
    // MY팀을 전체 바로 뒤에 둔다.
    final teams = [
      for (final team in kKboTeams)
        if (team.code == favorite) team,
      for (final team in kKboTeams)
        if (team.code != favorite) team,
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        HeroPanel(
          padding: const EdgeInsets.only(top: 4, bottom: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ChipRow(
                children: [
                  ToggleChip(
                    label: '전체',
                    onHero: true,
                    active: selected == null,
                    onTap: () => teamNotifier.select(null),
                  ),
                  for (final team in teams)
                    ToggleChip(
                      label: team.visibleName,
                      onHero: true,
                      leading: TeamLogo(teamCode: team.code, size: 20),
                      active: selected == team.code,
                      onTap: () => teamNotifier.select(team.code),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.heroCaption(selected),
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      team?.countLine ?? recent.countLine,
                      style: AppText.screenTitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _ChipRow(
          children: [
            for (final k in MovementKind.values)
              ToggleChip(
                label: k.label,
                active: kind == k,
                onTap: () =>
                    ref.read(selectedMovementKindProvider.notifier).select(k),
              ),
          ],
        ),
        if (team == null)
          _LeagueView(recent: recent, kind: kind)
        else
          _TeamView(movements: team, kind: kind),
      ],
    );
  }
}

/// 옆으로 넘기는 칩 한 줄 (좌우 여백 16, 칩 사이 8).
class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            child,
          ],
        ],
      ),
    );
  }
}

class _LeagueView extends StatelessWidget {
  const _LeagueView({required this.recent, required this.kind});

  final RecentMovements recent;
  final MovementKind kind;

  @override
  Widget build(BuildContext context) {
    final faEligible = recent.faEligible.where(kind.matches).toList();
    final joinAndStay = recent.joinAndStay.where(kind.matches).toList();
    final outgoing = recent.outgoing.where(kind.matches).toList();
    final empty = faEligible.isEmpty && joinAndStay.isEmpty && outgoing.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Text(
            recent.guideText,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ),
        if (empty)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: EmptyStateCard(title: RecentMovements.emptyText),
          ),
        if (faEligible.isNotEmpty)
          _Group(title: 'FA 자격 취득', rows: faEligible, league: true),
        if (joinAndStay.isNotEmpty)
          _Group(title: '영입 · 잔류', rows: joinAndStay, league: true),
        if (outgoing.isNotEmpty)
          _Group(title: '이탈', rows: outgoing, league: true),
      ],
    );
  }
}

class _TeamView extends StatelessWidget {
  const _TeamView({required this.movements, required this.kind});

  final TeamMovements movements;
  final MovementKind kind;

  @override
  Widget build(BuildContext context) {
    final faEligible = movements.faEligible.where(kind.matches).toList();
    final joinAndStay = movements.joinAndStay.where(kind.matches).toList();
    final outgoing = movements.outgoing.where(kind.matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (faEligible.isNotEmpty)
          _Group(
            title: 'FA 자격 취득',
            note: '${faEligible.length}명 · 수에는 안 셈',
            rows: faEligible,
          ),
        _Group(
          title: '영입 · 잔류',
          rows: joinAndStay,
          emptyText: '아직 영입·잔류 소식이 없어요',
        ),
        _Group(title: '이탈', rows: outgoing, emptyText: '아직 이탈 소식이 없어요'),
      ],
    );
  }
}

/// 묶음 제목(오른쪽 `N명`)과 흰 목록 카드. 줄이 없으면 [emptyText] 카드.
class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.rows,
    this.league = false,
    this.note,
    this.emptyText,
  });

  final String title;
  final List<PlayerMovement> rows;

  /// 전체 보기 줄(구단 로고, 회색 배지, `KT → 한화` 아랫줄).
  final bool league;
  final String? note;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final emptyText = this.emptyText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title, trailing: note ?? '${rows.length}명'),
        if (rows.isEmpty && emptyText != null)
          EmptyStateCard(title: emptyText)
        else
          AppListCard(
            children: [
              for (final m in rows)
                _MovementListRow(movement: m, league: league),
            ],
          ),
      ],
    );
  }
}

/// 한 줄: (전체 보기면 구단 로고) `이름 포지션` / `아랫줄 · 날짜`, 오른쪽 배지.
class _MovementListRow extends StatelessWidget {
  const _MovementListRow({required this.movement, required this.league});

  final PlayerMovement movement;
  final bool league;

  @override
  Widget build(BuildContext context) {
    final note = movement.nameNote;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
      child: Row(
        children: [
          if (league) ...[
            TeamLogo(teamCode: movement.teamCode, size: 30),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: movement.playerName),
                      if (note != null)
                        TextSpan(
                          text: ' $note',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  movement.listCaption(league: league),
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
          const SizedBox(width: 10),
          MovementBadge(movement, neutral: league),
        ],
      ),
    );
  }
}
