import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/player_movement.dart';

/// `FA 영입`, `트레이드` 같은 구분 배지.
class MovementBadge extends StatelessWidget {
  const MovementBadge(this.movement, {super.key});

  final PlayerMovement movement;

  @override
  Widget build(BuildContext context) {
    final (color, background) = switch (movement.tone) {
      MovementTone.incoming => (AppColors.accent, AppColors.accentSoft),
      MovementTone.stay => (AppColors.retain, AppColors.retainSoft),
      MovementTone.faEligible => (AppColors.info, AppColors.infoSoft),
      MovementTone.neutral => (AppColors.textMutedOnTint, AppColors.mutedSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        movement.typeLabel,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 이동 한 줄: (구단 로고) 배지, 선수, 아랫줄, 날짜.
class MovementRow extends StatelessWidget {
  const MovementRow({
    required this.movement,
    required this.caption,
    this.showTeamLogo = false,
    super.key,
  });

  final PlayerMovement movement;
  final String caption;
  final bool showTeamLogo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          if (showTeamLogo) ...[
            TeamLogo(teamCode: movement.teamCode, size: 28),
            const SizedBox(width: 10),
          ],
          MovementBadge(movement),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movement.titleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (caption.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            movement.dateText,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// 이동 목록 카드 (구분선으로 나눈 줄들).
class MovementListCard extends StatelessWidget {
  const MovementListCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.surfaceHigh),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// 영입·잔류·이탈 수 세 칸.
class MovementCountCells extends StatelessWidget {
  const MovementCountCells({
    required this.incoming,
    required this.stay,
    required this.outgoing,
    super.key,
  });

  final int incoming;
  final int stay;
  final int outgoing;

  @override
  Widget build(BuildContext context) {
    Widget cell(int value, String label, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        cell(incoming, '영입', AppColors.accent),
        const SizedBox(width: 10),
        cell(stay, '잔류', AppColors.retain),
        const SizedBox(width: 10),
        cell(outgoing, '이탈', AppColors.textPrimary),
      ],
    );
  }
}
