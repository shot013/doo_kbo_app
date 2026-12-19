import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/recent_form_badge.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/game_preview.dart';
import '../../domain/entities/team_preview_stats.dart';
import '../providers/game_providers.dart';

/// "오늘의 경기" 카드는 [Game] 인스턴스를 넘기는데, 이 화면은 위쪽 면에 표시할
/// 팀과 날짜·구장·시각만 필요하다. 이 record로 정규화해 화면이 도메인 타입을
/// 몰라도 되게 한다. ("최근 경기 결과" 카드는 프리뷰 대신 경기 요약을 연다.)
typedef GamePreviewMatchup = ({
  String homeTeamCode,
  String homeTeamVisibleName,
  String awayTeamCode,
  String awayTeamVisibleName,

  /// 예: `04.18 (토) · 잠실`
  String headLabel,

  /// 예: `18:30`. 시각이 없으면 빈 문자열.
  String startTime,
});

/// 경기 프리뷰 (KAN-179 B10, 예상도 full/04). 항목은 지금 앱 그대로(팀 전력비교
/// 6줄, 선발투수 매치업 9줄), 원정 왼쪽·홈 오른쪽, 좋은 쪽 강조 없음.
class GamePreviewScreen extends ConsumerWidget {
  const GamePreviewScreen({required this.gameId, this.matchup, super.key});

  static const routeName = 'gamePreview';
  static const routePath = '/games/:id/preview';

  final String gameId;

  /// 카드에서 넘어올 때 이미 갖고 있던 경기 정보를 그대로 받아 위쪽 면에
  /// 표시한다. 딥링크 등으로 이 값 없이 접근하면 위쪽 면을 비워 둔다.
  final GamePreviewMatchup? matchup;

  static const notFoundMessage = '아직 이 경기의 프리뷰 정보가 없습니다.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final previewAsync = ref.watch(gamePreviewProvider(gameId));
    final matchup = this.matchup;

    return Scaffold(
      appBar: AppBar(title: const Text('경기 프리뷰')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          HeroPanel(
            padding: const EdgeInsets.fromLTRB(24, 2, 24, 18),
            child: matchup == null
                ? const SizedBox.shrink()
                : _MatchupHeader(matchup: matchup),
          ),
          ...previewAsync.when(
            data: (preview) => _sections(preview),
            loading: () => const [
              SectionHeader(title: '팀 전력비교'),
              SkeletonCard(lines: 6),
            ],
            error: (error, stackTrace) => [
              const SizedBox(height: 16),
              if (error is NotFoundFailure)
                const EmptyStateCard(title: notFoundMessage)
              else
                ErrorRetryCard(
                  error: error,
                  what: '프리뷰 정보',
                  onRetry: () => ref.invalidate(gamePreviewProvider(gameId)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _sections(GamePreview preview) {
    final away = preview.awayTeam;
    final home = preview.homeTeam;
    final awayPitcher = preview.awayPitcher;
    final homePitcher = preview.homePitcher;
    return [
      const SectionHeader(title: '팀 전력비교'),
      AppListCard(
        children: [
          _textRow('최근 성적', away.record, home.record),
          _ComparisonRow(
            label: '최근 5경기',
            away: _RecentForm(stats: away),
            home: _RecentForm(stats: home),
          ),
          _textRow('팀 평균자책', away.era, home.era),
          _textRow('팀 타율', away.battingAverage, home.battingAverage),
          _textRow('경기당 득점', away.avgRunsScored, home.avgRunsScored),
          _textRow('경기당 실점', away.avgRunsAllowed, home.avgRunsAllowed),
        ],
      ),
      const SectionHeader(title: '선발투수 매치업'),
      AppListCard(
        children: [
          _PitcherNames(away: awayPitcher.name, home: homePitcher.name),
          _textRow('구질', awayPitcher.style, homePitcher.style),
          _textRow('시즌 성적', awayPitcher.seasonRecord, homePitcher.seasonRecord),
          _textRow(
            '상대 전적',
            awayPitcher.headToHeadRecord,
            homePitcher.headToHeadRecord,
          ),
          _textRow('평균자책', awayPitcher.era, homePitcher.era),
          _textRow('WAR', awayPitcher.war, homePitcher.war),
          _textRow('등판 경기', awayPitcher.games, homePitcher.games),
          _textRow('평균 이닝', awayPitcher.avgInnings, homePitcher.avgInnings),
          _textRow(
            '퀄리티스타트',
            awayPitcher.qualityStarts,
            homePitcher.qualityStarts,
          ),
          _textRow('WHIP', awayPitcher.whip, homePitcher.whip),
        ],
      ),
    ];
  }

  static Widget _textRow(String label, String? away, String? home) =>
      _ComparisonRow(
        label: label,
        away: _Value(away, alignEnd: false),
        home: _Value(home, alignEnd: true),
      );
}

/// 원정 로고·이름, 가운데 날짜·구장과 큰 시각, 홈 로고·이름.
class _MatchupHeader extends StatelessWidget {
  const _MatchupHeader({required this.matchup});

  final GamePreviewMatchup matchup;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TeamHeader(
          code: matchup.awayTeamCode,
          label: matchup.awayTeamVisibleName,
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                matchup.headLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              if (matchup.startTime.isNotEmpty)
                Text(
                  matchup.startTime,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                  ),
                ),
            ],
          ),
        ),
        _TeamHeader(
          code: matchup.homeTeamCode,
          label: matchup.homeTeamVisibleName,
        ),
      ],
    );
  }
}

class _TeamHeader extends StatelessWidget {
  const _TeamHeader({required this.code, required this.label});

  final String code;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: Column(
        children: [
          TeamLogo(teamCode: code, size: 44),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// 비교 표 한 줄: 원정 값(왼쪽) · 항목 이름(가운데) · 홈 값(오른쪽). 줄을 바꾸지
/// 않고 칸이 좁으면 글자를 줄인다.
class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.away,
    required this.home,
  });

  final String label;
  final Widget away;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 42),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Align(alignment: Alignment.centerLeft, child: away),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Align(alignment: Alignment.centerRight, child: home),
            ),
          ],
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.value, {required this.alignEnd});

  final String? value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    // 글자 크게에서도 줄을 바꾸지 않고 칸에 맞게 줄인다.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: Text(
        value ?? '-',
        maxLines: 1,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
      ),
    );
  }
}

/// 최근 5경기 승패 칸. 서버 글자를 읽지 못하면 글자 그대로 보인다.
class _RecentForm extends StatelessWidget {
  const _RecentForm({required this.stats});

  final TeamPreviewStats stats;

  @override
  Widget build(BuildContext context) {
    final codes = stats.recentFormCodes;
    if (codes == null) return _Value(stats.recentForm, alignEnd: false);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, code) in codes.indexed) ...[
            if (index > 0) const SizedBox(width: 3),
            RecentFormBadge(result: code, size: 22),
          ],
        ],
      ),
    );
  }
}

/// 선발투수 매치업 맨 윗줄: 두 투수 이름.
class _PitcherNames extends StatelessWidget {
  const _PitcherNames({required this.away, required this.home});

  final String? away;
  final String? home;

  static const _style = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w800,
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(child: Text(away ?? '-', style: _style)),
            Expanded(
              child: Text(
                home ?? '-',
                textAlign: TextAlign.right,
                style: _style,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
