import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'team_logo.dart';

/// 경기 카드의 한 줄: `로고 홈팀(아랫줄)  가운데  원정팀(아랫줄) 로고`.
/// 오늘의 경기와 최근 경기 결과 카드가 같이 쓴다.
class MatchupRow extends StatelessWidget {
  const MatchupRow({
    required this.homeTeamCode,
    required this.homeName,
    required this.awayTeamCode,
    required this.awayName,
    required this.center,
    this.homeSub,
    this.awaySub,
    super.key,
  });

  final String homeTeamCode;
  final String homeName;
  final Widget? homeSub;
  final String awayTeamCode;
  final String awayName;
  final Widget? awaySub;
  final Widget center;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TeamLogo(teamCode: homeTeamCode, size: 40),
        const SizedBox(width: 8),
        Expanded(
          child: _TeamText(
            name: homeName,
            sub: homeSub,
            alignment: CrossAxisAlignment.start,
          ),
        ),
        SizedBox(width: 92, child: Center(child: center)),
        Expanded(
          child: _TeamText(
            name: awayName,
            sub: awaySub,
            alignment: CrossAxisAlignment.end,
          ),
        ),
        const SizedBox(width: 8),
        TeamLogo(teamCode: awayTeamCode, size: 40),
      ],
    );
  }
}

class _TeamText extends StatelessWidget {
  const _TeamText({required this.name, required this.alignment, this.sub});

  final String name;
  final Widget? sub;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final sub = this.sub;
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (sub != null) ...[const SizedBox(height: 2), sub],
      ],
    );
  }
}

/// 큰 점수 `3 : 2`. 가운데 쌍점은 흐리게.
class ScoreText extends StatelessWidget {
  const ScoreText({required this.home, required this.away, super.key});

  final int home;
  final int away;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$home'),
          const TextSpan(
            text: ' : ',
            style: TextStyle(color: AppColors.textMuted),
          ),
          TextSpan(text: '$away'),
        ],
      ),
      maxLines: 1,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}
