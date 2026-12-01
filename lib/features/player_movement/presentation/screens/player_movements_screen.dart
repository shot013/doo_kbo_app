import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../domain/entities/player_movements.dart';
import '../providers/player_movement_providers.dart';
import '../widgets/movement_row.dart';

/// 화면에서 고른 구단. null이면 전체. 처음 값은 라우트의 `team`.
final selectedMovementTeamProvider = NotifierProvider.autoDispose
    .family<SelectedMovementTeamNotifier, String?, String?>(
      SelectedMovementTeamNotifier.new,
    );

class SelectedMovementTeamNotifier extends Notifier<String?> {
  SelectedMovementTeamNotifier(this._initial);

  final String? _initial;

  @override
  String? build() => _initial;

  void select(String? teamCode) => state = teamCode;
}

/// 전력 보강 현황 (정책서 5.10, 킥오프 1605672 3장, 예상도 08).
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
        const SizedBox(height: 16),
        if (selected == null)
          _LeagueView(data: data)
        else
          _TeamView(movements: data.team(selected)),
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
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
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
  const _LeagueView({required this.data});

  final PlayerMovements data;

  @override
  Widget build(BuildContext context) {
    final league = data.league;
    if (league.isEmpty) return const _Empty('아직 등록된 주요 이동이 없어요.');
    return MovementListCard(
      children: [
        for (final m in league)
          MovementRow(
            movement: m,
            caption: m.leagueViewCaption,
            showTeamLogo: true,
          ),
      ],
    );
  }
}

class _TeamView extends StatelessWidget {
  const _TeamView({required this.movements});

  final TeamMovements movements;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MovementCountCells(
          incoming: movements.incomingCount,
          stay: movements.stayCount,
          outgoing: movements.outgoingCount,
        ),
        const SizedBox(height: 24),
        const _SectionTitle('영입 · 잔류'),
        if (movements.joinAndStay.isEmpty)
          const _Empty('아직 영입·잔류 소식이 없어요.')
        else
          MovementListCard(
            children: [
              for (final m in movements.joinAndStay)
                MovementRow(movement: m, caption: m.teamViewCaption),
            ],
          ),
        const SizedBox(height: 24),
        const _SectionTitle('이탈'),
        if (movements.outgoing.isEmpty)
          const _Empty('아직 이탈 소식이 없어요.')
        else
          MovementListCard(
            children: [
              for (final m in movements.outgoing)
                MovementRow(movement: m, caption: m.teamViewCaption),
            ],
          ),
        if (movements.folded.isNotEmpty) ...[
          const SizedBox(height: 16),
          _FoldedSection(movements: movements),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 방출·군 입대 등. 처음에는 접혀 있다.
class _FoldedSection extends StatelessWidget {
  const _FoldedSection({required this.movements});

  final TeamMovements movements;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('folded-${movements.teamCode}'),
          iconColor: AppColors.textMuted,
          collapsedIconColor: AppColors.textMuted,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
          title: Text(
            movements.foldedTitle,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          children: [
            for (final m in movements.folded)
              MovementRow(movement: m, caption: m.teamViewCaption),
          ],
        ),
      ),
    );
  }
}
