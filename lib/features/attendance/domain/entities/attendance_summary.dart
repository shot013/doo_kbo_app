import 'package:equatable/equatable.dart';

import 'attendance_record.dart';

/// 한 시즌의 직관 요약 세 칸 (킥오프 1605672 3장, 정책서 5.10).
///
/// 휴대폰에 저장된 기록만으로 계산한다. 직관 승률은 MY팀이 뛴 끝난 경기의
/// 승 ÷ (승 + 패)이고 무승부와 취소·연기·끝나지 않은 경기는 뺀다.
class AttendanceSummary extends Equatable {
  const AttendanceSummary({
    required this.count,
    required this.wins,
    required this.losses,
    required this.hasFavoriteTeam,
    required this.stadiums,
  });

  /// [records]는 한 시즌의 살아 있는 기록. 최근 경기 순이면 [stadiums]도 최근에
  /// 간 구장 순이 된다.
  factory AttendanceSummary.of(
    List<AttendanceRecord> records, {
    required String? favoriteTeamCode,
  }) {
    var wins = 0;
    var losses = 0;
    final stadiums = <String>[];
    for (final record in records) {
      switch (record.badgeFor(favoriteTeamCode)) {
        case AttendanceBadge.win:
          wins++;
        case AttendanceBadge.loss:
          losses++;
        default:
          break;
      }
      final stadium = record.stadium?.trim();
      if (stadium != null &&
          stadium.isNotEmpty &&
          !stadiums.contains(stadium)) {
        stadiums.add(stadium);
      }
    }
    return AttendanceSummary(
      count: records.length,
      wins: wins,
      losses: losses,
      hasFavoriteTeam: favoriteTeamCode != null,
      stadiums: List.unmodifiable(stadiums),
    );
  }

  final int count;
  final int wins;
  final int losses;
  final bool hasFavoriteTeam;

  /// 다녀온 구장 (같은 구장은 한 번).
  final List<String> stadiums;

  /// 예: `7경기`
  String get countText => '$count경기';

  bool get hasWinRate => wins + losses > 0;

  /// 예: `.571`, `1.000`. 계산할 경기가 없으면 `-`.
  String get winRateText {
    if (!hasWinRate) return '-';
    final rate = (wins / (wins + losses)).toStringAsFixed(3);
    return rate.startsWith('0') ? rate.substring(1) : rate;
  }

  /// 승률 칸 아랫줄. 예: `4승 3패`. MY팀이 없으면 고르라는 안내.
  String get winRateCaption {
    if (!hasFavoriteTeam) return 'MY팀을 고르면 보여요';
    if (!hasWinRate) return 'MY팀 경기 기록이 없어요';
    return '$wins승 $losses패';
  }

  /// 홈 나의 직관 줄. 예: `8경기 · 5승 3패 · 승률 .625`. 승패를 셀 경기가
  /// 없으면 경기 수만 (KAN-179).
  String get homeLine {
    if (!hasWinRate) return countText;
    return '$countText · $wins승 $losses패 · 승률 $winRateText';
  }

  /// 비시즌 홈 나의 직관 둘째 줄. 예: `다녀온 구장 3곳 · 마지막 10.31 (토) 잠실`
  /// (KAN-179 예상도 offDec). [lastVisit]는 [AttendanceRecord.lastVisitText].
  String visitLine(String lastVisit) =>
      stadiums.isEmpty ? lastVisit : '다녀온 구장 $stadiumCountText · $lastVisit';

  /// 나의 직관 위쪽 면 큰 승률 위 글자. 예: `직관 승률 · 5승 3패`,
  /// MY팀이 없으면 `직관 승률 · MY팀을 고르면 보여요` (KAN-179 예상도 myAttendance).
  String get heroCaption => '직관 승률 · $winRateCaption';

  /// 위쪽 면 오른쪽 둘째 줄. 예: `구장 3곳 · 잠실, 문학, 수원`(최근에 간 순),
  /// 넷 이상이면 `… 외 N`. 구장을 모르면 null.
  String? get heroStadiumLine {
    if (stadiums.isEmpty) return null;
    final names = stadiums.length <= 3
        ? stadiums.join(', ')
        : '${stadiums.take(3).join(', ')} 외 ${stadiums.length - 3}';
    return '구장 $stadiumCountText · $names';
  }

  /// 예: `3곳`
  String get stadiumCountText => '${stadiums.length}곳';

  @override
  List<Object?> get props => [count, wins, losses, hasFavoriteTeam, stadiums];
}
