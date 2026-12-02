import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../domain/entities/player_movement.dart';
import '../../domain/entities/player_movements.dart';
import '../providers/player_movement_providers.dart';
import '../widgets/movement_row.dart';

/// 전력 보강 현황 (정책서 5.10, 킥오프 1605672·2031617 3장, 예상도
/// stove-league-all-workflow/01).
class PlayerMovementsScreen extends ConsumerWidget {
  const PlayerMovementsScreen({this.initialTeamCode, super.key});

  static const routeName = 'playerMovements';
  static const routePath = '/player-movements';

  /// 처음 고를 구단. null이면 전체.
  final String? initialTeamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(playerMovementsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: const Text('전력 보강 현황'),
      ),
      body: movements.when(
        data: (data) => _Body(data: data, initialTeamCode: initialTeamCode),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.textPrimary),
        ),
        error: (error, stackTrace) => Center(
          child: Text(
            error is AppFailure ? error.message : '전력 보강 현황을 불러오지 못했어요.',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.data, required this.initialTeamCode});

  final PlayerMovements data;
  final String? initialTeamCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedMovementTeamProvider(initialTeamCode));
    final kind = ref.watch(selectedMovementKindProvider);
    final favorite = ref.watch(favoriteTeamCodeProvider).value;
    // MY팀을 전체 바로 뒤에 둔다.
    final teams = [
      for (final team in kKboTeams)
        if (team.code == favorite) team,
      for (final team in kKboTeams)
        if (team.code != favorite) team,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(
          data.headerText,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _TeamChip(
                label: '전체',
                selected: selected == null,
                onTap: () => ref
                    .read(
                      selectedMovementTeamProvider(initialTeamCode).notifier,
                    )
                    .select(null),
              ),
              for (final team in teams)
                _TeamChip(
                  teamCode: team.code,
                  label: team.visibleName,
                  selected: selected == team.code,
                  onTap: () => ref
                      .read(
                        selectedMovementTeamProvider(initialTeamCode).notifier,
                      )
                      .select(team.code),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final k in MovementKind.values)
                _KindChip(
                  label: k.label,
                  selected: kind == k,
                  onTap: () =>
                      ref.read(selectedMovementKindProvider.notifier).select(k),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (selected == null)
          _LeagueView(recent: data.recentLeague(movementToday(ref)), kind: kind)
        else
          _TeamView(movements: data.team(selected), kind: kind),
      ],
    );
  }
}

class _TeamChip extends StatelessWidget {
  const _TeamChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.teamCode,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? teamCode;

  @override
  Widget build(BuildContext context) {
    final teamCode = this.teamCode;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.accent : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: selected ? AppColors.accent : AppColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (teamCode != null) ...[
                  TeamLogo(teamCode: teamCode, size: 18),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? AppColors.onAccent : AppColors.textMuted,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 종류 칩. 구단 칩보다 작고 테두리로 구분한다.
class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: selected ? AppColors.surfaceHigh : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.surfaceHigh : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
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
    Widget list(List<PlayerMovement> rows) => MovementListCard(
      children: [
        for (final m in rows)
          MovementRow(
            movement: m,
            caption: m.leagueViewCaption,
            showTeamLogo: true,
          ),
      ],
    );
    final empty = faEligible.isEmpty && joinAndStay.isEmpty && outgoing.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          recent.guideText,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (empty) const _Empty(RecentMovements.emptyText),
        if (faEligible.isNotEmpty) ...[
          _SectionTitle('FA 자격 취득', note: '${faEligible.length}명'),
          list(faEligible),
          const SizedBox(height: 24),
        ],
        if (joinAndStay.isNotEmpty) ...[
          const _SectionTitle('영입 · 잔류'),
          list(joinAndStay),
          const SizedBox(height: 24),
        ],
        if (outgoing.isNotEmpty) ...[const _SectionTitle('이탈'), list(outgoing)],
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
    Widget list(List<PlayerMovement> rows) => MovementListCard(
      children: [
        for (final m in rows)
          MovementRow(movement: m, caption: m.teamViewCaption),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MovementCountCells(
          incoming: movements.incomingCount,
          stay: movements.stayCount,
          outgoing: movements.outgoingCount,
        ),
        const SizedBox(height: 24),
        if (faEligible.isNotEmpty) ...[
          _SectionTitle('FA 자격 취득', note: '${faEligible.length}명 · 수에는 안 셈'),
          list(faEligible),
          const SizedBox(height: 24),
        ],
        const _SectionTitle('영입 · 잔류'),
        if (joinAndStay.isEmpty)
          const _Empty('아직 영입·잔류 소식이 없어요.')
        else
          list(joinAndStay),
        const SizedBox(height: 24),
        const _SectionTitle('이탈'),
        if (outgoing.isEmpty)
          const _Empty('아직 이탈 소식이 없어요.')
        else
          list(outgoing),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.note});

  final String title;

  /// 제목 옆 작은 글씨. 예: `3명 · 수에는 안 셈`
  final String? note;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (note != null) ...[
            const SizedBox(width: 6),
            Text(
              note,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}
