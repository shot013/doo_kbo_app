import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../../game/domain/entities/pitcher_decision_type.dart';
import '../../domain/entities/game_summary.dart';
import '../../domain/entities/pitcher_appearance.dart';
import 'summary_card.dart';

/// 묶음 버튼 "투수 교체": 팀별 카드를 원정 → 홈 순서로 (정책서 5.8).
class PitchingTab extends StatelessWidget {
  const PitchingTab({required this.summary, required this.game, super.key});

  final GameSummary summary;
  final GameResult game;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PitchingTeamCard(
          teamCode: summary.awayTeamCode,
          teamName: game.visibleNameOf(summary.awayTeamCode),
          pitchers: summary.awayPitchers,
          summary: summary,
        ),
        const SizedBox(height: 12),
        PitchingTeamCard(
          teamCode: summary.homeTeamCode,
          teamName: game.visibleNameOf(summary.homeTeamCode),
          pitchers: summary.homePitchers,
          summary: summary,
        ),
      ],
    );
  }
}

class PitchingTeamCard extends StatelessWidget {
  const PitchingTeamCard({
    required this.teamCode,
    required this.teamName,
    required this.pitchers,
    required this.summary,
    super.key,
  });

  final String teamCode;
  final String teamName;
  final List<PitcherAppearance> pitchers;
  final GameSummary summary;

  @override
  Widget build(BuildContext context) {
    return SummaryCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TeamLogo(teamCode: teamCode, size: 24),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$teamName 투수',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${pitchers.length}명',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          if (pitchers.isEmpty)
            const SizedBox(height: 10)
          else ...[
            const SizedBox(height: 12),
            _OutsBar(
              pitchers: pitchers,
              inningCount: summary.lineScore.inningCount,
              totalOuts: summary.totalOutsSlots,
            ),
            _PitcherTable(
              pitchers: pitchers,
              showsPitchCount: summary.showsPitchCount,
              showsRuns: summary.showsRuns,
            ),
          ],
        ],
      ),
    );
  }
}

/// 아웃카운트 비율 막대. 투수별 칸 길이 = 잡은 아웃 수, 칸 사이 2 간격, 칸은
/// 옅은 강조색과 회색을 번갈아 쓴다. 던지지 않은 칸(9회말 미진행 등)은 "—".
class _OutsBar extends StatelessWidget {
  const _OutsBar({
    required this.pitchers,
    required this.inningCount,
    required this.totalOuts,
  });

  final List<PitcherAppearance> pitchers;
  final int inningCount;
  final int totalOuts;

  static const double _barHeight = 28;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final pitchedOuts = pitchers.fold(0, (sum, p) => sum + p.outs);
    final remaining = totalOuts - pitchedOuts;

    final segments = <Widget>[];
    for (final (index, pitcher) in pitchers.indexed) {
      if (pitcher.outs <= 0) continue;
      final even = index.isEven;
      if (segments.isNotEmpty) segments.add(const SizedBox(width: 2));
      segments.add(
        Expanded(
          flex: pitcher.outs,
          child: Container(
            alignment: Alignment.center,
            color: even ? hero.soft : AppColors.track,
            child: _FittingName(
              pitcher.playerName,
              color: even ? hero.onSoft : AppColors.textMuted,
            ),
          ),
        ),
      );
    }
    if (remaining > 0) {
      if (segments.isNotEmpty) segments.add(const SizedBox(width: 2));
      segments.add(
        Expanded(
          flex: remaining,
          child: const Center(
            child: Text(
              '—',
              style: TextStyle(color: AppColors.textFaint, fontSize: 11),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: _barHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: segments,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var inning = 1; inning <= inningCount; inning++)
              Expanded(
                child: Text(
                  '$inning',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textFaint,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// 막대 안의 투수 이름. 짧게 던진 투수는 칸이 좁아 이름이 잘려 보이므로
/// (`우규`, `주`), 다 들어가지 않으면 비워 둔다. 이름은 아래 표에 모두 있다.
class _FittingName extends StatelessWidget {
  const _FittingName(this.name, {required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: color,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: name, style: style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final fits = painter.width <= constraints.maxWidth - 4;
        painter.dispose();
        if (!fits) return const SizedBox.shrink();
        return Text(name, maxLines: 1, style: style);
      },
    );
  }
}

/// 투수 표: `투수 · 교체 | 이닝 | 투구 | 실점 | 결정` (결정 칸 너비 52, 리뷰 1차
/// 반영 규칙).
class _PitcherTable extends StatelessWidget {
  const _PitcherTable({
    required this.pitchers,
    required this.showsPitchCount,
    required this.showsRuns,
  });

  final List<PitcherAppearance> pitchers;
  final bool showsPitchCount;
  final bool showsRuns;

  static const double _inningsWidth = 40;
  static const double _pitchWidth = 36;
  static const double _runsWidth = 32;
  static const double _decisionWidth = 52;

  @override
  Widget build(BuildContext context) {
    final accent = HeroColors.of(context).accent;
    return Column(
      children: [
        _line(
          minHeight: 28,
          name: const Text('투수 · 교체', style: _headerStyle),
          innings: '이닝',
          pitches: '투구',
          runs: '실점',
          style: _headerStyle,
          decision: const Text(
            '결정',
            textAlign: TextAlign.right,
            style: _headerStyle,
          ),
        ),
        for (final pitcher in pitchers)
          _line(
            minHeight: 46,
            name: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  pitcher.playerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  pitcher.entryLabel,
                  style: TextStyle(
                    color: pitcher.highlightsEntry
                        ? accent
                        : AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: pitcher.highlightsEntry
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
            innings: pitcher.inningsPitchedLabel,
            pitches: pitcher.pitchCountLabel,
            runs: pitcher.runsLabel,
            style: _valueStyle,
            decision: _DecisionBadge(pitcher: pitcher),
          ),
      ],
    );
  }

  Widget _line({
    required double minHeight,
    required Widget name,
    required String innings,
    required String pitches,
    required String runs,
    required TextStyle style,
    required Widget decision,
  }) {
    Widget number(String text, double width) => SizedBox(
      width: width,
      child: Text(text, textAlign: TextAlign.right, style: style),
    );
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(child: name),
          number(innings, _inningsWidth),
          if (showsPitchCount) number(pitches, _pitchWidth),
          if (showsRuns) number(runs, _runsWidth),
          SizedBox(
            width: _decisionWidth,
            child: Align(alignment: Alignment.centerRight, child: decision),
          ),
        ],
      ),
    );
  }

  static const _headerStyle = TextStyle(
    color: AppColors.textMuted,
    fontSize: 12,
  );

  static const _valueStyle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
  );
}

/// 승·패·세·홀 배지. 승만 강조색, 나머지는 회색.
class _DecisionBadge extends StatelessWidget {
  const _DecisionBadge({required this.pitcher});

  final PitcherAppearance pitcher;

  @override
  Widget build(BuildContext context) {
    final label = pitcher.decisionLabel;
    if (label == null) return const SizedBox.shrink();
    return StatusBadge(
      label: label,
      tone: pitcher.decision == PitcherDecisionType.win
          ? BadgeTone.accent
          : BadgeTone.gray,
    );
  }
}
