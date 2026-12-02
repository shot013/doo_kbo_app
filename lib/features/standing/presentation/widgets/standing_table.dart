import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/standing.dart';

/// 순위표. 팀 줄을 누르면 [onTeamTap]을 부르고(팀 상세), MY팀 줄은 옅은 색으로
/// 표시한다 (킥오프 1605672 3장, 예상도 05).
class StandingTable extends StatelessWidget {
  const StandingTable({
    super.key,
    required this.standings,
    this.favoriteTeamCode,
    this.onTeamTap,
  });

  final List<Standing> standings;
  final String? favoriteTeamCode;
  final ValueChanged<String>? onTeamTap;

  static const TextStyle _headerStyle = TextStyle(
    color: AppColors.textMuted,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle _cellStyle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _buildRow(
            rank: const Text('순위', style: _headerStyle),
            team: const Text('팀', style: _headerStyle),
            wins: const Text(
              '승',
              style: _headerStyle,
              textAlign: TextAlign.center,
            ),
            losses: const Text(
              '패',
              style: _headerStyle,
              textAlign: TextAlign.center,
            ),
            draws: const Text(
              '무',
              style: _headerStyle,
              textAlign: TextAlign.center,
            ),
            winRate: const Text(
              '승률',
              style: _headerStyle,
              textAlign: TextAlign.center,
            ),
            gamesBehind: const Text(
              '게임차',
              style: _headerStyle,
              textAlign: TextAlign.center,
            ),
            trailing: const SizedBox.shrink(),
          ),
        ),
        const Divider(color: AppColors.surfaceHigh, height: 16),
        for (final standing in standings) ...[
          Material(
            color: standing.teamCode == favoriteTeamCode
                ? AppColors.accent.withValues(alpha: 0.1)
                : Colors.transparent,
            child: InkWell(
              onTap: onTeamTap == null
                  ? null
                  : () => onTeamTap!(standing.teamCode),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: _buildRow(
                  rank: Text('${standing.rank}', style: _cellStyle),
                  team: _TeamBadge(standing: standing),
                  wins: Text(
                    '${standing.wins}',
                    style: _cellStyle,
                    textAlign: TextAlign.center,
                  ),
                  losses: Text(
                    '${standing.losses}',
                    style: _cellStyle,
                    textAlign: TextAlign.center,
                  ),
                  draws: Text(
                    '${standing.draws}',
                    style: _cellStyle,
                    textAlign: TextAlign.center,
                  ),
                  winRate: Text(
                    standing.winRate,
                    style: _cellStyle,
                    textAlign: TextAlign.center,
                  ),
                  gamesBehind: Text(
                    standing.gamesBehind ?? '-',
                    style: _cellStyle,
                    textAlign: TextAlign.center,
                  ),
                  trailing: onTeamTap == null
                      ? const SizedBox.shrink()
                      : const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                ),
              ),
            ),
          ),
          const Divider(color: AppColors.surfaceHigh, height: 1),
        ],
      ],
    );
  }

  static Widget _buildRow({
    required Widget rank,
    required Widget team,
    required Widget wins,
    required Widget losses,
    required Widget draws,
    required Widget winRate,
    required Widget gamesBehind,
    required Widget trailing,
  }) {
    return Row(
      children: [
        Expanded(flex: 2, child: rank),
        Expanded(flex: 5, child: team),
        Expanded(flex: 2, child: wins),
        Expanded(flex: 2, child: losses),
        Expanded(flex: 2, child: draws),
        Expanded(flex: 3, child: winRate),
        Expanded(flex: 3, child: gamesBehind),
        SizedBox(width: 20, child: trailing),
      ],
    );
  }
}

class _TeamBadge extends StatelessWidget {
  const _TeamBadge({required this.standing});

  final Standing standing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TeamLogo(teamCode: standing.teamCode, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            standing.teamVisibleName,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
