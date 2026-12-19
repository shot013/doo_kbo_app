import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../../core/widgets/toggle_chip.dart';
import '../../../attendance/presentation/widgets/attend_game_button.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../domain/entities/game_summary.dart';
import '../../domain/entities/summary_game_list.dart';
import '../providers/game_summary_providers.dart';
import '../widgets/hero_line_score.dart';
import '../widgets/pinch_hitter_tab.dart';
import '../widgets/pitching_tab.dart';
import '../widgets/runs_tab.dart';
import '../widgets/summary_card.dart';

/// 경기 요약 (정책서 5.8, KAN-179 예상도 full/04). 위쪽 면에 경기 칩, 점수,
/// 점수표를 두고 바로 아래 직관 체크, 그 아래 묶음 버튼(득점 장면·투수 교체·
/// 대타). HOME 빈 카드 버튼과 최근 경기 결과 카드에서는 최근 경기일로, 나의
/// 직관 목록에서는 [date]로 연다.
class GameSummaryScreen extends ConsumerWidget {
  const GameSummaryScreen({this.initialGameId, this.date, super.key});

  static const routeName = 'gameSummary';
  static const routePath = '/game-summary';

  /// 처음 선택할 경기. 최근 경기 결과 카드에서 열면 그 경기, 빈 카드
  /// 버튼에서 열면 null(MY팀 경기 → 첫 경기).
  final String? initialGameId;

  /// 경기 칩을 보일 날짜 `YYYY-MM-DD`. null이면 최근 경기일.
  final String? date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = this.date;
    final resultsAsync = date == null
        ? ref.watch(recentGameResultsProvider)
        : ref.watch(gameResultsOnDateProvider(date));
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final gameList = SummaryGameList(
      resultsAsync.value ?? const [],
      favoriteTeamCode: favoriteTeamCode,
      isRecent: date == null,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('경기 요약'),
        actions: [
          if (!gameList.isEmpty) _DatePill(gameList.dateLabel),
          const SizedBox(width: 12),
        ],
      ),
      body: resultsAsync.when(
        data: (games) => games.isEmpty
            ? _CenteredMessage(
                date == null ? '최근 종료된 경기가 없습니다' : '이 날 종료된 경기가 없습니다',
              )
            : _SummaryBody(gameList: gameList, initialGameId: initialGameId),
        loading: () => ListView(
          children: const [
            HeroPanel(child: SizedBox(height: 180)),
            SizedBox(height: 16),
            SkeletonCard(lines: 4),
          ],
        ),
        error: (error, stackTrace) => ListView(
          children: [
            const HeroPanel(child: SizedBox.shrink()),
            const SizedBox(height: 16),
            ErrorRetryCard(
              error: error,
              what: '경기 결과',
              onRetry: () => date == null
                  ? ref.invalidate(recentGameResultsProvider)
                  : ref.invalidate(gameResultsOnDateProvider(date)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 앱바 오른쪽 날짜. 날짜를 바꾸는 기능은 없어 누르는 동작 없이 보이기만 한다.
class _DatePill extends StatelessWidget {
  const _DatePill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hero.glass,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(label, style: TextStyle(color: hero.onHero, fontSize: 14)),
    );
  }
}

class _SummaryBody extends ConsumerWidget {
  const _SummaryBody({required this.gameList, required this.initialGameId});

  final SummaryGameList gameList;
  final String? initialGameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedSummaryGameIdProvider);
    final game = gameList.select(selectedId ?? initialGameId)!;
    // 요약이 없는 경기(404)로 바꾸면 묶음 버튼이 사라져도, 다른 경기로 돌아왔을
    // 때 보던 버튼을 유지하도록 화면이 떠 있는 동안 상태를 붙잡아 둔다.
    ref.listen(gameSummaryTabProvider, (_, _) {});

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        HeroPanel(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            children: [
              _GameChips(gameList: gameList, selected: game),
              const SizedBox(height: 14),
              _Score(game: game),
              _HeroLineScoreSlot(game: game),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: AttendGameButton(game: game),
        ),
        _SummarySection(game: game),
      ],
    );
  }
}

class _GameChips extends ConsumerWidget {
  const _GameChips({required this.gameList, required this.selected});

  final SummaryGameList gameList;
  final GameResult selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: gameList.games.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final game = gameList.games[index];
          return ToggleChip(
            label: gameList.chipLabel(game),
            active: game.gameId == selected.gameId,
            onHero: true,
            onTap: () => ref
                .read(selectedSummaryGameIdProvider.notifier)
                .select(game.gameId),
          );
        },
      ),
    );
  }
}

/// 원정(왼쪽)·홈(오른쪽) 로고와 큰 점수, 그 아래 구장·결정 투수 줄. 기존 최근
/// 경기 결과 데이터로 그려서 요약을 받지 못해도 보인다. 진 쪽 점수와 이름은
/// 가늘게(리뷰 1차 반영 규칙).
class _Score extends StatelessWidget {
  const _Score({required this.game});

  final GameResult game;

  @override
  Widget build(BuildContext context) {
    FontWeight scoreWeight(String teamCode) =>
        game.winnerTeamCode != null && !game.isWinner(teamCode)
        ? FontWeight.w500
        : FontWeight.w900;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              _ScoreTeam(
                teamCode: game.awayTeamCode,
                name: game.awayTeamVisibleName,
                winner: game.isWinner(game.awayTeamCode),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${game.awayScore}',
                        style: TextStyle(
                          fontWeight: scoreWeight(game.awayTeamCode),
                        ),
                      ),
                      TextSpan(
                        text: ' : ',
                        style: TextStyle(
                          fontSize: 30,
                          color: HeroColors.of(
                            context,
                          ).onHero.withValues(alpha: 0.5),
                        ),
                      ),
                      TextSpan(
                        text: '${game.homeScore}',
                        style: TextStyle(
                          fontWeight: scoreWeight(game.homeTeamCode),
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 56, height: 1),
                ),
              ),
              _ScoreTeam(
                teamCode: game.homeTeamCode,
                name: game.homeTeamVisibleName,
                winner: game.isWinner(game.homeTeamCode),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            game.summaryMetaLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _ScoreTeam extends StatelessWidget {
  const _ScoreTeam({
    required this.teamCode,
    required this.name,
    required this.winner,
  });

  final String teamCode;
  final String name;
  final bool winner;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(
        children: [
          TeamLogo(teamCode: teamCode, size: 44),
          const SizedBox(height: 4),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: winner ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

/// 위쪽 면의 점수표 자리. 요약을 받는 동안은 같은 높이의 빈 판을 두어 아래가
/// 밀리지 않게 하고, 요약이 없거나 받지 못하면 점수표 없이 끝낸다.
class _HeroLineScoreSlot extends ConsumerWidget {
  const _HeroLineScoreSlot({required this.game});

  final GameResult game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(gameSummaryProvider(game.gameId));
    return switch (summaryAsync) {
      AsyncData(:final value) => HeroLineScore(
        lineScore: value.lineScore,
        game: game,
      ),
      AsyncError() => const SizedBox.shrink(),
      _ => Container(
        height: 92,
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        decoration: BoxDecoration(
          color: HeroColors.of(context).glass,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    };
  }
}

/// 묶음 버튼과 요약 영역. 위쪽 면과 따로 그려, 요약 요청이 실패해도 점수는
/// 그대로 보인다. 요약이 없으면(404) 묶음 버튼을 숨기고 문구만 보인다.
class _SummarySection extends ConsumerWidget {
  const _SummarySection({required this.game});

  final GameResult game;

  static const notFoundMessage = '아직 이 경기의 요약 정보가 없습니다.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(gameSummaryProvider(game.gameId));

    return summaryAsync.when(
      data: (summary) => _SummaryTabs(summary: summary, game: game),
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: SkeletonCard(lines: 4),
      ),
      error: (error, stackTrace) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: error is NotFoundFailure
            ? const SummaryMessageCard(notFoundMessage)
            : ErrorRetryCard(
                error: error,
                what: '요약 정보',
                onRetry: () => ref.invalidate(gameSummaryProvider(game.gameId)),
              ),
      ),
    );
  }
}

class _SummaryTabs extends ConsumerWidget {
  const _SummaryTabs({required this.summary, required this.game});

  final GameSummary summary;
  final GameResult game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(gameSummaryTabProvider);
    const tabs = GameSummaryTab.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: SegmentedTabs(
            labels: [for (final option in tabs) option.label],
            selected: tabs.indexOf(tab),
            onSelect: (index) =>
                ref.read(gameSummaryTabProvider.notifier).select(tabs[index]),
          ),
        ),
        switch (tab) {
          GameSummaryTab.runs => RunsTab(summary: summary),
          GameSummaryTab.pitching => PitchingTab(summary: summary, game: game),
          GameSummaryTab.pinchHitters => PinchHitterTab(
            summary: summary,
            game: game,
          ),
        },
      ],
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
      ),
    );
  }
}
