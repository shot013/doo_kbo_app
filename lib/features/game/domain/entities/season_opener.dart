import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_label.dart';
import 'game.dart';

/// 다음 시즌 개막일과 그날 경기 (비시즌 홈 개막 카운트다운 띠, 킥오프 1605672 3장).
class SeasonOpener extends Equatable {
  const SeasonOpener({
    required this.seasonYear,
    required this.date,
    required this.games,
  });

  /// [games]는 정규시즌 경기를 시각 순으로 받은 것. 비어 있으면 null(일정 없음).
  static SeasonOpener? fromGames(int seasonYear, List<Game> games) {
    if (games.isEmpty) return null;
    final date = games.first.gameDate;
    return SeasonOpener(
      seasonYear: seasonYear,
      date: date,
      games: List.unmodifiable(games.where((g) => g.gameDate == date)),
    );
  }

  final int seasonYear;

  /// `YYYY-MM-DD`
  final String date;
  final List<Game> games;

  /// 개막까지 남은 날. [today]는 `YYYY-MM-DD`. 읽지 못하면 null.
  int? daysUntil(String today) {
    final from = DateTime.tryParse(today);
    final to = DateTime.tryParse(date);
    if (from == null || to == null) return null;
    return to.difference(from).inDays;
  }

  /// 예: `D-116`, 당일은 `D-DAY`. 지났거나 읽지 못하면 null(띠를 숨긴다).
  String? dDayText(String today) {
    final days = daysUntil(today);
    if (days == null || days < 0) return null;
    return days == 0 ? 'D-DAY' : 'D-$days';
  }

  /// 예: `3.27 (토) 두산 vs LG`. MY팀 경기가 없으면 `3.27 (토) 개막전 5경기`.
  String matchupText(String? favoriteTeamCode) {
    final parsed = DateTime.tryParse(date);
    final day = parsed == null
        ? date
        : '${parsed.month}.${parsed.day.toString().padLeft(2, '0')} '
              '(${koreanWeekday(date)})';
    for (final game in games) {
      if (game.homeTeamCode == favoriteTeamCode ||
          game.awayTeamCode == favoriteTeamCode) {
        final mine = game.homeTeamCode == favoriteTeamCode;
        final me = mine ? game.homeTeamVisibleName : game.awayTeamVisibleName;
        final them = mine ? game.awayTeamVisibleName : game.homeTeamVisibleName;
        return '$day $me vs $them';
      }
    }
    return '$day 개막전 ${games.length}경기';
  }

  /// 비시즌 홈을 개막 준비 구성으로 보일지 (KAN-174, 킥오프 6651931 3장).
  /// [today](`YYYY-MM-DD`)가 개막 시즌 해의 1월 1일 이후이고 개막일이 지나지
  /// 않았을 때.
  bool isOpeningPrep(String today) =>
      isOpeningPrepSeason(today, seasonYear) && dDayText(today) != null;

  /// 큰 카운트다운의 윗글. 당일은 `2027 시즌 개막`.
  String countdownTitle(String today) =>
      daysUntil(today) == 0 ? '$seasonYear 시즌 개막' : '$seasonYear 시즌 개막까지';

  /// 예: `03.20 (토)` (KAN-174 새 부품의 날짜 표기).
  String get dateLabel => monthDayWithWeekday(date);

  /// [game]이 개막일 경기인지 (MY팀 개막 일정의 `개막전` 배지).
  bool isOpeningGame(Game game) => game.gameDate == date;

  /// [favoriteTeamCode]의 개막일 경기. 없으면 null.
  Game? gameOf(String? favoriteTeamCode) {
    if (favoriteTeamCode == null) return null;
    return games.where((g) => g.involves(favoriteTeamCode)).firstOrNull;
  }

  /// [favoriteTeamCode]가 나오지 않는 개막일 경기.
  List<Game> otherGames(String? favoriteTeamCode) => favoriteTeamCode == null
      ? games
      : games.where((g) => !g.involves(favoriteTeamCode)).toList();

  /// 큰 카운트다운 오른쪽 둘째 줄. MY팀 경기면 `LG vs 두산 · 잠실`(MY팀 먼저,
  /// 구장이 없으면 팀만), 아니면 `개막전 5경기`.
  String countdownCaption(String? favoriteTeamCode) {
    final game = gameOf(favoriteTeamCode);
    if (game == null) return '개막전 ${games.length}경기';
    final mine = game.homeTeamCode == favoriteTeamCode;
    final me = mine ? game.homeTeamVisibleName : game.awayTeamVisibleName;
    final them = mine ? game.awayTeamVisibleName : game.homeTeamVisibleName;
    final stadium = game.stadium ?? '';
    return ['$me vs $them', if (stadium.isNotEmpty) stadium].join(' · ');
  }

  /// 위쪽 면 오른쪽 첫 줄 (KAN-179 예상도 offJan). 예: `03.20 (토) 14:00`.
  /// MY팀 경기(없으면 첫 경기)의 시각이 정해지지 않았으면 날짜만.
  String heroDateTime(String? favoriteTeamCode) {
    final game = gameOf(favoriteTeamCode) ?? games.firstOrNull;
    if (game == null || !game.hasStartTime) return dateLabel;
    return '$dateLabel ${game.startTimeLabel}';
  }

  /// 위쪽 면 오른쪽 둘째 줄. MY팀 경기면 `개막전 · 잠실 두산전`(구장이 없으면
  /// `개막전 · 두산전`), 아니면 `개막전 5경기`.
  String heroCaption(String? favoriteTeamCode) {
    final game = gameOf(favoriteTeamCode);
    if (game == null || favoriteTeamCode == null) {
      return '개막전 ${games.length}경기';
    }
    final stadium = game.stadium ?? '';
    final opponent = game.opponentLabelOf(favoriteTeamCode);
    return stadium.isEmpty ? '개막전 · $opponent' : '개막전 · $stadium $opponent';
  }

  @override
  List<Object?> get props => [seasonYear, date, games];
}

/// [today](`YYYY-MM-DD`)가 [seasonYear]의 1월 1일 이후인지. 개막 일정을
/// 불러오기 전에도 개막 준비 구성의 빈 틀을 둘지 정할 때 쓴다 (KAN-174).
bool isOpeningPrepSeason(String today, int seasonYear) =>
    today.compareTo('$seasonYear-01-01') >= 0;
