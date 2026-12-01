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

  @override
  List<Object?> get props => [seasonYear, date, games];
}
