import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_label.dart';
import '../../../../core/utils/team_name.dart';
import 'game_status.dart';

class Game extends Equatable {
  const Game({
    required this.id,
    required this.seasonYear,
    required this.gameDate,
    required this.scheduledAt,
    required this.stadium,
    required this.homeTeamCode,
    required this.homeTeamName,
    required this.awayTeamCode,
    required this.awayTeamName,
    required this.homeScore,
    required this.awayScore,
    required this.homeStarterPitcher,
    required this.awayStarterPitcher,
    required this.currentInning,
    required this.status,
    this.updatedAt,
  });

  final String id;
  final int seasonYear;
  final String gameDate;
  final DateTime scheduledAt;
  final String? stadium;
  final String homeTeamCode;
  final String homeTeamName;
  final String awayTeamCode;
  final String awayTeamName;
  final int? homeScore;
  final int? awayScore;
  final String? homeStarterPitcher;
  final String? awayStarterPitcher;
  final String? currentInning;
  final GameStatus status;

  /// 서버가 이 경기를 마지막으로 받아 온 시각. 경기 일정·점수는 매시 수집할
  /// 때마다 새로 찍힌다 (KAN-153 B6). 옛 응답에는 없다.
  final DateTime? updatedAt;

  String get homeTeamVisibleName => shortTeamName(homeTeamName);
  String get awayTeamVisibleName => shortTeamName(awayTeamName);

  /// 경기 중인지.
  bool get isLive => status == GameStatus.inProgress;

  /// 점수를 보일 수 있는지: 경기 중이거나 끝났고 두 팀 점수가 모두 있다.
  bool get hasScore =>
      (isLive || status == GameStatus.finished) &&
      homeScore != null &&
      awayScore != null;

  bool get isFinished => status == GameStatus.finished;

  /// 취소·연기된 경기. 직관 체크를 할 수 없다.
  bool get isCancelledOrPostponed =>
      status == GameStatus.cancelled || status == GameStatus.postponed;

  bool involves(String teamCode) =>
      homeTeamCode == teamCode || awayTeamCode == teamCode;

  /// 예정 시각의 한국 시간 `HH:MM`.
  String get startTimeLabel => _kstTime(scheduledAt);

  /// 경기 시각이 정해졌는지. 서버는 시각이 없는 일정을 한국 시간 00:00으로
  /// 저장하므로 그 값이면 시각 없음으로 본다 (KAN-174).
  bool get hasStartTime {
    final kst = scheduledAt.toUtc().add(const Duration(hours: 9));
    return kst.hour != 0 || kst.minute != 0;
  }

  /// 일정 줄의 시각. 시각이 없으면 빈 문자열 (`미정` 같은 글자를 쓰지 않는다).
  String get startTimeOrEmpty => hasStartTime ? startTimeLabel : '';

  /// [teamCode]의 상대 팀 코드.
  String opponentCodeOf(String teamCode) =>
      homeTeamCode == teamCode ? awayTeamCode : homeTeamCode;

  /// 개막 일정 카드의 상대 (KAN-174). 예: `두산전`.
  String opponentLabelOf(String teamCode) =>
      '${homeTeamCode == teamCode ? awayTeamVisibleName : homeTeamVisibleName}전';

  /// 개막 일정 카드의 홈·원정과 구장 (KAN-174). 예: `홈 · 잠실`, 구장이 없으면
  /// `원정`.
  String homeAwayPlaceOf(String teamCode) {
    final stadium = this.stadium ?? '';
    return [
      homeTeamCode == teamCode ? '홈' : '원정',
      if (stadium.isNotEmpty) stadium,
    ].join(' · ');
  }

  /// 오늘 경기 카드 윗줄의 장소 (KAN-153). 경기 예정이면 `18:30 잠실`, 그 밖에는
  /// 구장만. 둘 다 없으면 빈 문자열.
  String get metaPlaceLabel {
    final stadium = this.stadium ?? '';
    return [
      if (status == GameStatus.scheduled) startTimeLabel,
      if (stadium.isNotEmpty) stadium,
    ].join(' ');
  }

  /// MY팀 경기 카드의 선발 줄. 예: `선발 곽빈`. 선발이 없으면 빈 문자열.
  String get awayStarterLabel => _starterLabel(awayStarterPitcher);

  /// MY팀 경기 카드의 선발 줄. 예: `선발 임찬규`. 선발이 없으면 빈 문자열.
  String get homeStarterLabel => _starterLabel(homeStarterPitcher);

  static String _starterLabel(String? name) =>
      name == null || name.trim().isEmpty ? '' : '선발 ${name.trim()}';

  /// 이닝 글자. 예: `5회말`, 모르면 `진행 중`.
  String get inningLabel => currentInning ?? '진행 중';

  /// MY팀 경기 카드 윗줄 왼쪽 (KAN-179 예상도 full/01). 경기 중 `오늘 잠실`
  /// (뒤에 이닝을 따로 붙인다), 끝남 `잠실 · 경기 종료`, 그 밖 `18:30 잠실 · 경기 예정`.
  String get cardHeadLabel {
    final stadium = this.stadium ?? '';
    return switch (status) {
      GameStatus.inProgress => stadium.isEmpty ? '오늘' : '오늘 $stadium',
      GameStatus.finished => [
        if (stadium.isNotEmpty) stadium,
        status.label,
      ].join(' · '),
      _ => [
        if (metaPlaceLabel.isNotEmpty) metaPlaceLabel,
        GameStatus.scheduled.label,
      ].join(' · '),
    };
  }

  /// 취소·연기 카드 윗줄. 예: `18:30 잠실`. 시각이 없으면 구장만.
  String get timeAndStadiumLabel {
    final stadium = this.stadium ?? '';
    return [
      if (hasStartTime) startTimeLabel,
      if (stadium.isNotEmpty) stadium,
    ].join(' ');
  }

  /// 홈 한 줄 목록의 상태 글자. 예정은 시작 시각, 경기 중은 이닝.
  String get rowStateLabel => switch (status) {
    GameStatus.scheduled => hasStartTime ? startTimeLabel : status.label,
    GameStatus.inProgress => inningLabel,
    _ => status.label,
  };

  /// 점수 옆 `HH:MM 기준` (KAN-153 B6). 진행 중인 경기, 그리고 시작 시각이
  /// 지났는데 아직 경기 예정인 경기에만 적는다. 서버 시각이 없으면 null.
  String? baseTimeLabel(DateTime now) {
    final updatedAt = this.updatedAt;
    if (updatedAt == null) return null;
    final startedButScheduled =
        status == GameStatus.scheduled && now.isAfter(scheduledAt);
    if (!isLive && !startedButScheduled) return null;
    return '${_kstTime(updatedAt)} 기준';
  }

  /// 경기 프리뷰 위쪽 면의 시각 위 줄 (KAN-179 예상도 full/04). 예:
  /// `04.18 (토) · 잠실`, 구장이 없으면 날짜만.
  String get previewHeadLabel {
    final stadium = this.stadium;
    final date = monthDayWithWeekday(gameDate);
    return stadium == null || stadium.isEmpty ? date : '$date · $stadium';
  }

  /// 다음 경기 줄 (KAN-153 B3). 예: `04.21 (화) 18:30 · 문학 SSG전` (KAN-179 예상도).
  /// [teamCode]의 상대 팀을 적는다. 구장이 없으면 뺀다.
  String nextGameLabel(String teamCode) {
    final opponent = homeTeamCode == teamCode
        ? awayTeamVisibleName
        : homeTeamVisibleName;
    final stadium = this.stadium;
    final place = stadium == null || stadium.isEmpty
        ? '$opponent전'
        : '$stadium $opponent전';
    return '${monthDayWithWeekday(gameDate)} $startTimeLabel · $place';
  }

  static String _kstTime(DateTime time) {
    final kst = time.toUtc().add(const Duration(hours: 9));
    final hour = kst.hour.toString().padLeft(2, '0');
    final minute = kst.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  List<Object?> get props => [
    id,
    seasonYear,
    gameDate,
    scheduledAt,
    stadium,
    homeTeamCode,
    homeTeamName,
    awayTeamCode,
    awayTeamName,
    homeScore,
    awayScore,
    homeStarterPitcher,
    awayStarterPitcher,
    currentInning,
    status,
    updatedAt,
  ];
}
