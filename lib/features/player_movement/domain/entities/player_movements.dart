import 'package:equatable/equatable.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/utils/date_label.dart';
import 'player_movement.dart';

/// 한 구단의 영입·잔류·이탈 수와 목록 (전력 보강 현황, 구단별 보기).
class TeamMovements extends Equatable {
  const TeamMovements({
    required this.teamCode,
    required this.incomingCount,
    required this.stayCount,
    required this.outgoingCount,
    required this.faEligible,
    required this.joinAndStay,
    required this.outgoing,
  });

  final String teamCode;
  final int incomingCount;
  final int stayCount;
  final int outgoingCount;

  /// FA 자격 취득. 맨 위 묶음이고 수에 세지 않는다. 최신순.
  final List<PlayerMovement> faEligible;

  /// 영입·잔류 (등록·복귀, 방향을 정하지 못한 FA 계약 포함). 최신순.
  final List<PlayerMovement> joinAndStay;

  /// 이탈 (방출·군 입대·임의해지, 치료·재활 포함). 최신순.
  final List<PlayerMovement> outgoing;

  /// 위쪽 면 큰 줄. 예: `영입 3 · 잔류 2 · 이탈 4` (KAN-179 예상도 stove-team).
  String get countLine =>
      '영입 $incomingCount · 잔류 $stayCount · 이탈 $outgoingCount';

  /// 홈 카드에 보일 최근 이동 (FA 자격 취득을 뺀 모든 종류).
  List<PlayerMovement> recent(int count) {
    final all = [...joinAndStay, ...outgoing]..sort(byNewest);
    return all.take(count).toList();
  }

  /// 홈 카드의 FA 자격 취득 한 줄. 예: `3명 · 양OO, 허OO, 최OO`,
  /// 넷 이상이면 `5명 · 양OO, 허OO, 최OO 외`. 없으면 null.
  String? get faEligibleSummary {
    if (faEligible.isEmpty) return null;
    const shown = 3;
    final names = faEligible.take(shown).map((m) => m.playerName).join(', ');
    final more = faEligible.length > shown ? ' 외' : '';
    return '${faEligible.length}명 · $names$more';
  }

  @override
  List<Object?> get props => [
    teamCode,
    incomingCount,
    stayCount,
    outgoingCount,
    faEligible,
    joinAndStay,
    outgoing,
  ];
}

/// 묶음 순서: FA 자격 취득 → 영입·잔류 → 이탈 (사용자 요청 2026-12-02).
bool _isJoinOrStay(PlayerMovement m) =>
    !m.isFaEligible && m.direction != MovementDirection.outgoing;

bool _isOutgoing(PlayerMovement m) =>
    !m.isFaEligible && m.direction == MovementDirection.outgoing;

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

  /// 홈 전력 보강 현황 첫 줄 끝. 예: `12.02 업데이트`. 수집 시각이 없으면 null.
  String? get updatedText {
    final scraped = lastScrapedAt?.toLocal();
    if (scraped == null) return null;
    final month = scraped.month.toString().padLeft(2, '0');
    final day = scraped.day.toString().padLeft(2, '0');
    return '$month.$day 업데이트';
  }

  /// 위쪽 면 윗줄. 구단을 고르면 `두산 스토브리그 · 12.18 기준`, 전체면
  /// `2026-27 스토브리그 · 12.18 기준` (KAN-179 예상도 stove-*). 수집 시각이
  /// 없으면 `· 기준`을 뺀다.
  String heroCaption(String? teamCode) {
    final previous = seasonYear - 1;
    final next = (seasonYear % 100).toString().padLeft(2, '0');
    final title = teamCode == null
        ? '$previous-$next'
        : kboTeamVisibleName(teamCode);
    final scraped = lastScrapedAt?.toLocal();
    if (scraped == null) return '$title 스토브리그';
    return '$title 스토브리그 · ${monthDayLabel(isoDate(scraped))} 기준';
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
      faEligible: [
        for (final m in mine)
          if (m.isFaEligible) m,
      ],
      joinAndStay: [
        for (final m in mine)
          if (_isJoinOrStay(m)) m,
      ],
      outgoing: [
        for (final m in mine)
          if (_isOutgoing(m)) m,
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

  /// 묶음별 (최신순). FA 자격 취득 → 영입·잔류 → 이탈 순서로 보인다.
  List<PlayerMovement> get faEligible => [
    for (final m in movements)
      if (m.isFaEligible) m,
  ];

  List<PlayerMovement> get joinAndStay => [
    for (final m in movements)
      if (_isJoinOrStay(m)) m,
  ];

  List<PlayerMovement> get outgoing => [
    for (final m in movements)
      if (_isOutgoing(m)) m,
  ];

  /// 홈 카드 "최근 소식": FA 자격 취득을 뺀 최근 이동.
  List<PlayerMovement> get moves => [
    for (final m in movements)
      if (!m.isFaEligible) m,
  ];

  /// 예: `최근 7일 (11.26 ~ 12.02) 이동이에요. 그 전 소식은 구단을 골라 보세요.`
  String get guideText =>
      '최근 ${PlayerMovements.recentDays}일 (${monthDayLabel(from)} ~ '
      '${monthDayLabel(to)}) 이동이에요. 그 전 소식은 구단을 골라 보세요.';

  /// 위쪽 면 큰 줄. 예: `최근 7일 이동 12명`.
  String get countLine =>
      '최근 ${PlayerMovements.recentDays}일 이동 ${movements.length}명';

  static const emptyText = '최근 ${PlayerMovements.recentDays}일 동안 이동이 없어요';

  @override
  List<Object?> get props => [from, to, movements];
}
