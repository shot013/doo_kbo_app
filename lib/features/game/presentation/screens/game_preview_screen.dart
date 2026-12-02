import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/game_preview.dart';
import '../providers/game_providers.dart';

/// "오늘의 경기" 카드는 [Game] 인스턴스를 넘기는데, 이 화면은 헤더에 표시할
/// 팀 코드/표시명 4개만 필요하다. 이 record로 정규화해 화면이 도메인 타입을
/// 몰라도 되게 한다. ("최근 경기 결과" 카드는 프리뷰 대신 경기 요약을 연다.)
typedef GamePreviewMatchup = ({
  String homeTeamCode,
  String homeTeamVisibleName,
  String awayTeamCode,
  String awayTeamVisibleName,
});

class GamePreviewScreen extends ConsumerWidget {
  const GamePreviewScreen({required this.gameId, this.matchup, super.key});

  static const routeName = 'gamePreview';
  static const routePath = '/games/:id/preview';

  final String gameId;

  /// 카드에서 넘어올 때 이미 갖고 있던 팀 정보를 그대로 받아 헤더에 표시한다.
  /// 딥링크 등으로 이 값 없이 접근하면 헤더 없이 통계만 보여준다.
  final GamePreviewMatchup? matchup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final previewAsync = ref.watch(gamePreviewProvider(gameId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('경기 프리뷰')),
      body: previewAsync.when(
        data: (preview) => _GamePreviewBody(preview: preview, matchup: matchup),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.textPrimary),
        ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              error is NotFoundFailure
                  ? '아직 이 경기의 프리뷰 정보가 없습니다.'
                  : error is AppFailure
                  ? error.message
                  : '프리뷰 정보를 불러오지 못했습니다.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ),
        ),
      ),
    );
  }
}

class _GamePreviewBody extends StatelessWidget {
  const _GamePreviewBody({required this.preview, required this.matchup});

  final GamePreview preview;
  final GamePreviewMatchup? matchup;

  @override
  Widget build(BuildContext context) {
    final homeLabel = matchup?.homeTeamVisibleName ?? '홈';
    final awayLabel = matchup?.awayTeamVisibleName ?? '원정';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (matchup != null) _MatchupHeader(matchup: matchup!),
        if (matchup != null) const SizedBox(height: 20),
        _ComparisonTable(
          title: '팀 전력비교',
          homeLabel: homeLabel,
          awayLabel: awayLabel,
          rows: [
            (
              label: '최근 성적',
              home: preview.homeTeam.record,
              away: preview.awayTeam.record,
            ),
            (
              label: '최근 5경기',
              home: preview.homeTeam.recentForm,
              away: preview.awayTeam.recentForm,
            ),
            (
              label: '팀 평균자책',
              home: preview.homeTeam.era,
              away: preview.awayTeam.era,
            ),
            (
              label: '팀 타율',
              home: preview.homeTeam.battingAverage,
              away: preview.awayTeam.battingAverage,
            ),
            (
              label: '경기당 득점',
              home: preview.homeTeam.avgRunsScored,
              away: preview.awayTeam.avgRunsScored,
            ),
            (
              label: '경기당 실점',
              home: preview.homeTeam.avgRunsAllowed,
              away: preview.awayTeam.avgRunsAllowed,
            ),
          ],
        ),
        const SizedBox(height: 20),
        _ComparisonTable(
          title: '선발투수 매치업',
          homeLabel: homeLabel,
          awayLabel: awayLabel,
          homeSubLabel: preview.homePitcher.name,
          awaySubLabel: preview.awayPitcher.name,
          rows: [
            (
              label: '구질',
              home: preview.homePitcher.style,
              away: preview.awayPitcher.style,
            ),
            (
              label: '시즌 성적',
              home: preview.homePitcher.seasonRecord,
              away: preview.awayPitcher.seasonRecord,
            ),
            (
              label: '상대 전적',
              home: preview.homePitcher.headToHeadRecord,
              away: preview.awayPitcher.headToHeadRecord,
            ),
            (
              label: '평균자책',
              home: preview.homePitcher.era,
              away: preview.awayPitcher.era,
            ),
            (
              label: 'WAR',
              home: preview.homePitcher.war,
              away: preview.awayPitcher.war,
            ),
            (
              label: '등판 경기',
              home: preview.homePitcher.games,
              away: preview.awayPitcher.games,
            ),
            (
              label: '평균 이닝',
              home: preview.homePitcher.avgInnings,
              away: preview.awayPitcher.avgInnings,
            ),
            (
              label: '퀄리티스타트',
              home: preview.homePitcher.qualityStarts,
              away: preview.awayPitcher.qualityStarts,
            ),
            (
              label: 'WHIP',
              home: preview.homePitcher.whip,
              away: preview.awayPitcher.whip,
            ),
          ],
        ),
      ],
    );
  }
}

class _MatchupHeader extends StatelessWidget {
  const _MatchupHeader({required this.matchup});

  final GamePreviewMatchup matchup;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TeamHeader(
            code: matchup.homeTeamCode,
            label: matchup.homeTeamVisibleName,
          ),
        ),
        const Text(
          'VS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        Expanded(
          child: _TeamHeader(
            code: matchup.awayTeamCode,
            label: matchup.awayTeamVisibleName,
          ),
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
    return Column(
      children: [
        TeamLogo(teamCode: code, size: 44),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

typedef _ComparisonRow = ({String label, String? home, String? away});

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({
    required this.title,
    required this.homeLabel,
    required this.awayLabel,
    required this.rows,
    this.homeSubLabel,
    this.awaySubLabel,
  });

  final String title;
  final String homeLabel;
  final String awayLabel;

  /// 팀명 아래에 함께 보여줄 보조 라벨(예: 선발투수 이름). null이면 표시하지 않는다.
  final String? homeSubLabel;
  final String? awaySubLabel;
  final List<_ComparisonRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ColumnHeader(label: homeLabel, subLabel: homeSubLabel),
              ),
              const Expanded(child: SizedBox(height: 0)), // 가운데 VS 열
              Expanded(
                child: _ColumnHeader(label: awayLabel, subLabel: awaySubLabel),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.home ?? '-',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.away ?? '-',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ColumnHeader extends StatelessWidget {
  const _ColumnHeader({required this.label, this.subLabel});

  final String label;
  final String? subLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        if (subLabel != null && subLabel!.isNotEmpty)
          Column(
            children: [
              const SizedBox(height: 4),
              Text(
                subLabel!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
