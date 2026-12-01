/// HOME에 어떤 화면을 보일지 (킥오프 1605672 3장 "홈 전환").
enum HomeMode {
  /// 오늘의 경기, 나의 직관, 최근 경기 결과.
  season,

  /// 전력 보강 현황, MY팀 결산, 나의 직관, 시즌 1위.
  offseason,
}

/// 끝난 경기가 이 날수 안에 있으면 시즌 홈을 유지한다.
const offseasonAfterDays = 7;

/// 오늘 경기가 있거나 지난 7일 안에 끝난 경기가 있으면 시즌 홈, 아니면 비시즌 홈.
/// [latestFinishedGameDate]와 [today]는 `YYYY-MM-DD`. 날짜를 읽지 못하면 시즌 홈.
HomeMode homeModeOf({
  required bool hasTodayGames,
  required String? latestFinishedGameDate,
  required String today,
}) {
  if (hasTodayGames) return HomeMode.season;
  final todayDate = DateTime.tryParse(today);
  if (todayDate == null) return HomeMode.season;
  if (latestFinishedGameDate == null) return HomeMode.offseason;
  final latest = DateTime.tryParse(latestFinishedGameDate);
  if (latest == null) return HomeMode.season;
  final daysSince = todayDate.difference(latest).inDays;
  return daysSince <= offseasonAfterDays ? HomeMode.season : HomeMode.offseason;
}

/// 비시즌 홈이 돌아보는 끝난 시즌. 마지막 경기일의 연도이고, 경기가 없으면
/// 1~3월은 지난해, 그 밖은 올해.
int endedSeasonYear({
  required String? latestFinishedGameDate,
  required DateTime today,
}) {
  final latest = latestFinishedGameDate == null
      ? null
      : DateTime.tryParse(latestFinishedGameDate);
  if (latest != null) return latest.year;
  return today.month <= 3 ? today.year - 1 : today.year;
}
