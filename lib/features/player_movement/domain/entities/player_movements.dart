import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_label.dart';
import 'player_movement.dart';

/// 한 구단의 영입·잔류·이탈 수와 목록 (전력 보강 현황, 구단별 보기).
class TeamMovements extends Equatable {
  const TeamMovements({
    required this.teamCode,
    required this.incomingCount,
    required this.stayCount,
    required this.outgoingCount,
    required this.joinAndStay,
    required this.outgoing,
  });

  final String teamCode;
  final int incomingCount;
  final int stayCount;
  final int outgoingCount;

  /// 영입·잔류 (등록·복귀, 방향을 정하지 못한 FA 계약 포함). 최신순.
  final List<PlayerMovement> joinAndStay;

  /// 이탈 (방출·군 입대·임의해지, 치료·재활 포함). 최신순.
  final List<PlayerMovement> outgoing;

  /// 홈 카드에 보일 최근 이동 (모든 종류).
  List<PlayerMovement> recent(int count) {
    final all = [...joinAndStay, ...outgoing]..sort(byNewest);
    return all.take(count).toList();
  }

  @override
  List<Object?> get props => [
    teamCode,
    incomingCount,
    stayCount,
    outgoingCount,
    joinAndStay,
    outgoing,
  ];
}

/// 날짜 최신순, 같은 날은 id 순.
int byNewest(PlayerMovement a, PlayerMovement b) {
  final byDate = b.date.compareTo(a.date);
  return byDate != 0 ? byDate : a.id.compareTo(b.id);
}

/// `GET /player-movements` 응답 (KAN-113 명세 v1).
class PlayerMovements extends Equatable {
  const PlayerMovements({
    required this.seasonYear,
    required this.lastScrapedAt,
    required this.movements,
  });

  /// 대비 중인 시즌. 예: 2027
  final int seasonYear;

  /// 마지막으로 수집에 성공한 시각. 아직 없으면 null.
  final DateTime? lastScrapedAt;
  final List<PlayerMovement> movements;

  bool get isEmpty => movements.isEmpty;

  /// 예: `2027 시즌 대비 · 12.01 업데이트 · 최근 날짜순`. 수집 시각은 기기
  /// 시간대로.
  String get headerText {
    final scraped = lastScrapedAt?.toLocal();
    if (scraped == null) return '$seasonYear 시즌 대비 · 최근 날짜순';
    final month = scraped.month.toString().padLeft(2, '0');
    final day = scraped.day.toString().padLeft(2, '0');
    return '$seasonYear 시즌 대비 · $month.$day 업데이트 · 최근 날짜순';
  }

  /// 전체 보기: 모든 구단의 모든 이동을 최신순으로 한 줄씩. 트레이드·FA 이적은
  /// 받은 구단 쪽 항목만 남겨 같은 이동이 두 번 나오지 않게 한다.
  List<PlayerMovement> get league => [
    for (final m in movements)
      if (!_isMirroredOut(m)) m,
  ]..sort(byNewest);

  /// 구단 칩 "전체": [today](한국 날짜 `YYYY-MM-DD`)를 포함한 최근 7일 동안
  /// 공시된 이동 (킥오프 2031617 3장).
  RecentMovements recentLeague(String today) {
    // UTC로 계산해 기기 시간대의 서머타임에 날짜가 밀리지 않게 한다.
    final end = DateTime.parse('${today}T00:00:00Z');
    final start = isoDate(end.subtract(const Duration(days: recentDays - 1)));
    return RecentMovements(
      from: start,
      to: today,
      movements: [
        for (final m in league)
          if (m.date.compareTo(start) >= 0 && m.date.compareTo(today) <= 0) m,
      ],
    );
  }

  /// 구단 칩 "전체"가 보이는 기간(일).
  static const recentDays = 7;

  /// 상대 구단이 있는 이탈은 받은 구단의 영입 항목과 짝이다.
  static bool _isMirroredOut(PlayerMovement m) =>
      m.direction == MovementDirection.outgoing && m.otherTeamCode != null;

  TeamMovements team(String teamCode) {
    final mine = [
      for (final m in movements)
        if (m.teamCode == teamCode) m,
    ]..sort(byNewest);
    int count(MovementDirection d) =>
        mine.where((m) => m.counted && m.direction == d).length;
    return TeamMovements(
      teamCode: teamCode,
      incomingCount: count(MovementDirection.incoming),
      stayCount: count(MovementDirection.stay),
      outgoingCount: count(MovementDirection.outgoing),
      joinAndStay: [
        for (final m in mine)
          if (m.direction != MovementDirection.outgoing) m,
      ],
      outgoing: [
        for (final m in mine)
          if (m.direction == MovementDirection.outgoing) m,
      ],
    );
  }

  @override
  List<Object?> get props => [seasonYear, lastScrapedAt, movements];
}

/// 최근 며칠 동안의 전체 구단 이동 (구단 칩 "전체").
class RecentMovements extends Equatable {
  const RecentMovements({
    required this.from,
    required this.to,
    required this.movements,
  });

  /// `YYYY-MM-DD`, 둘 다 포함.
  final String from;
  final String to;

  /// 최신순.
  final List<PlayerMovement> movements;

  /// 예: `최근 7일 (11.26 ~ 12.02) 이동이에요. 그 전 소식은 구단을 골라 보세요.`
  String get guideText =>
      '최근 ${PlayerMovements.recentDays}일 (${monthDayLabel(from)} ~ '
      '${monthDayLabel(to)}) 이동이에요. 그 전 소식은 구단을 골라 보세요.';

  static const emptyText = '최근 ${PlayerMovements.recentDays}일 동안 이동이 없어요';

  @override
  List<Object?> get props => [from, to, movements];
}
