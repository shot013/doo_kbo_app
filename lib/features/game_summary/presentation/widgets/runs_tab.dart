import 'package:flutter/material.dart';

import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/game_summary.dart';
import '../../domain/entities/scoring_play.dart';
import 'summary_card.dart';

/// 묶음 버튼 "득점 장면" (KAN-179 A8). 점수표는 위쪽 면으로 올라갔고 이닝별
/// 득점 흐름 그래프는 점수표와 같은 내용이라 뺐다.
class RunsTab extends StatelessWidget {
  const RunsTab({required this.summary, super.key});

  final GameSummary summary;

  static const noRunsMessage = '득점 장면이 없었습니다.';

  @override
  Widget build(BuildContext context) {
    if (summary.isDetailPending) {
      return const SummaryMessageCard(detailPendingMessage);
    }
    if (summary.scoringPlays.isEmpty) {
      return const SummaryMessageCard(noRunsMessage);
    }
    return ScoringPlaysCard(plays: summary.scoringPlays);
  }
}

/// 득점 장면 목록. 점수가 난 순서대로 `이닝 | 팀 로고 | 설명 / [역전·동점] 점수`.
class ScoringPlaysCard extends StatelessWidget {
  const ScoringPlaysCard({required this.plays, super.key});

  final List<ScoringPlay> plays;

  @override
  Widget build(BuildContext context) {
    final accent = HeroColors.of(context).accent;
    return AppListCard(
      children: [
        for (final play in plays)
          SummaryListRow(
            inning: InningCell(
              number: play.inningNumberText,
              half: play.halfText,
            ),
            logo: TeamLogo(teamCode: play.teamCode, size: 28),
            title: play.description,
            subtitle: TextSpan(
              children: [
                if (play.tag case final tag?) ...[
                  TextSpan(
                    text: tag,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(text: ' · '),
                ],
                TextSpan(text: play.scoreLine),
              ],
            ),
          ),
      ],
    );
  }
}
