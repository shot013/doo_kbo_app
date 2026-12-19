import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../domain/entities/game_summary.dart';
import '../../domain/entities/pinch_hitter.dart';
import 'summary_card.dart';

/// 묶음 버튼 "대타": 팀별 대타 성적(원정·홈)과 기용 목록 (정책서 5.8).
class PinchHitterTab extends StatelessWidget {
  const PinchHitterTab({required this.summary, required this.game, super.key});

  final GameSummary summary;
  final GameResult game;

  static const noPinchHittersMessage = '대타 기용이 없었습니다.';

  @override
  Widget build(BuildContext context) {
    final appearances = summary.pinchHitterAppearances;
    final pending = summary.isDetailPending;
    if (!pending && !summary.hasPinchHitters) {
      return const SummaryMessageCard(noPinchHittersMessage);
    }

    final cards = <Widget>[
      if (appearances.isNotEmpty || summary.hasPinchHitterStats)
        SummaryCard(
          padding: const EdgeInsets.symmetric(vertical: 14),
          // 글자 크게에서는 두 팀을 위아래로 둔다(팀 이름 줄이 잘리지 않게).
          child: isLargeText(context)
              ? Column(
                  children: [
                    _TeamSummary(
                      summary: summary.awayPinchHitterSummary,
                      teamName: game.visibleNameOf(summary.awayTeamCode),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Divider(height: 1),
                    ),
                    _TeamSummary(
                      summary: summary.homePinchHitterSummary,
                      teamName: game.visibleNameOf(summary.homeTeamCode),
                    ),
                  ],
                )
              : IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _TeamSummary(
                          summary: summary.awayPinchHitterSummary,
                          teamName: game.visibleNameOf(summary.awayTeamCode),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: _TeamSummary(
                          summary: summary.homePinchHitterSummary,
                          teamName: game.visibleNameOf(summary.homeTeamCode),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      if (appearances.isNotEmpty)
        AppListCard(
          children: [
            for (final appearance in appearances)
              _AppearanceRow(appearance: appearance),
          ],
        )
      // 문자중계 수집 전에는 팀별 성적이 있으면 성적 카드만, 성적도 없으면
      // `대타 기용이 없었습니다.` 대신 수집 중 문구를 보인다 (정책서 5.8).
      else if (pending && !summary.hasPinchHitterStats)
        const SummaryMessageCard(detailPendingMessage),
    ];

    return Column(
      children: [
        for (final (index, card) in cards.indexed) ...[
          if (index > 0) const SizedBox(height: 12),
          card,
        ],
      ],
    );
  }
}

class _TeamSummary extends StatelessWidget {
  const _TeamSummary({required this.summary, required this.teamName});

  final PinchHitterSummary summary;
  final String teamName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TeamLogo(teamCode: summary.teamCode, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  summary.teamCountLabel(teamName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // 좁은 기기에서 '1타수 1안타 1타점'이 줄바꿈되지 않게 줄여서 맞춘다.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              summary.lineLabel,
              maxLines: 1,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceRow extends StatelessWidget {
  const _AppearanceRow({required this.appearance});

  final PinchHitterAppearance appearance;

  @override
  Widget build(BuildContext context) {
    final result = appearance.resultLabel;
    final good = appearance.isGoodResult;
    return SummaryListRow(
      inning: InningCell(
        number: appearance.inningNumberText,
        half: appearance.halfText,
      ),
      logo: TeamLogo(teamCode: appearance.teamCode, size: 28),
      title: appearance.nameLine,
      subtitle: TextSpan(text: appearance.pitcherLine),
      trailing: result == null
          ? null
          : Text(
              result,
              style: TextStyle(
                color: good
                    ? HeroColors.of(context).accent
                    : AppColors.textMuted,
                fontSize: 14,
                fontWeight: good ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
    );
  }
}
