import 'package:equatable/equatable.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/utils/date_label.dart';

/// 이 구단 입장에서의 방향 (KAN-113 명세 v1 `direction`).
enum MovementDirection { incoming, stay, outgoing }

/// 이동 구분 (KAN-113 명세 v1 `type`). 모르는 값은 [other].
enum MovementType {
  fa,
  trade,
  secondDraft,
  compensation,
  release,
  voluntaryRetire,
  military,
  other,
}

/// 배지 색의 갈래: 영입(초록), 잔류(금색), 그 밖(회색).
enum MovementTone { incoming, stay, neutral }

/// 선수 한 명의 이동 하나 (정책서 5.10, 킥오프 1605672 3장).
class PlayerMovement extends Equatable {
  const PlayerMovement({
    required this.id,
    required this.date,
    required this.teamCode,
    required this.direction,
    required this.type,
    required this.playerName,
    required this.position,
    required this.otherTeamCode,
    required this.major,
    required this.detail,
  });

  final String id;

  /// KBO 공시일 `YYYY-MM-DD`
  final String date;
  final String teamCode;

  /// null이면 잔류·이적을 정하지 못한 FA 계약. 수에 세지 않는다.
  final MovementDirection? direction;
  final MovementType type;
  final String playerName;
  final String? position;
  final String? otherTeamCode;

  /// 주요 이동(FA, 트레이드, 2차 드래프트, 보상선수). 아니면 접어 두는 항목.
  final bool major;

  /// 신인 지명권 트레이드의 "2027 신인드래프트 3R" 같은 설명. 보통 null.
  final String? detail;

  /// 영입·잔류·이탈 수에 세는 항목.
  bool get counted => major && direction != null;

  /// 배지. 예: `FA 영입`, `트레이드`, `보상선수`, `방출`.
  String get typeLabel => switch (type) {
    MovementType.fa => switch (direction) {
      MovementDirection.incoming => 'FA 영입',
      MovementDirection.stay => 'FA 잔류',
      MovementDirection.outgoing => 'FA 이적',
      null => 'FA 계약',
    },
    MovementType.trade => '트레이드',
    MovementType.secondDraft => '2차 드래프트',
    MovementType.compensation => '보상선수',
    MovementType.release => '방출',
    MovementType.voluntaryRetire => '임의해지',
    MovementType.military => '군 입대',
    MovementType.other => '이동',
  };

  MovementTone get tone => switch (direction) {
    MovementDirection.incoming => MovementTone.incoming,
    MovementDirection.stay => MovementTone.stay,
    _ => MovementTone.neutral,
  };

  /// 예: `김직관 · 외야수`, `신인 지명권 · 2027 신인드래프트 3R`
  String get titleText {
    final suffix = detail ?? position;
    return suffix == null || suffix.isEmpty
        ? playerName
        : '$playerName · $suffix';
  }

  /// 예: `11.28`
  String get dateText => monthDayLabel(date);

  String get teamName => kboTeamVisibleName(teamCode);

  String? get otherTeamName =>
      otherTeamCode == null ? null : kboTeamVisibleName(otherTeamCode!);

  /// 구단별 보기 아랫줄. 예: `KT에서 이적`, `재계약`, `NC로 이적`. 상대 구단이
  /// 없는 이탈(방출·군 입대 등)은 배지로 충분해 빈 문자열.
  String get teamViewCaption {
    final other = otherTeamName;
    return switch (direction) {
      MovementDirection.incoming => other == null ? '영입' : '$other에서 이적',
      MovementDirection.stay => '재계약',
      MovementDirection.outgoing => other == null ? '' : '${withRo(other)} 이적',
      null => '잔류·이적 확인 중',
    };
  }

  /// 전체 보기 아랫줄. 예: `키움 → 롯데`, `LG 재계약`.
  String get leagueViewCaption {
    final other = otherTeamName;
    return switch (direction) {
      MovementDirection.incoming =>
        other == null ? '$teamName 영입' : '$other → $teamName',
      MovementDirection.stay => '$teamName 재계약',
      MovementDirection.outgoing =>
        other == null ? '$teamName $typeLabel' : '$teamName → $other',
      null => '$teamName 계약',
    };
  }

  @override
  List<Object?> get props => [
    id,
    date,
    teamCode,
    direction,
    type,
    playerName,
    position,
    otherTeamCode,
    major,
    detail,
  ];
}

/// 받침에 맞춰 `로`/`으로`를 붙인다. 예: `NC로`, `롯데로`, `삼성으로`, `서울로`.
String withRo(String word) {
  if (word.isEmpty) return word;
  final code = word.codeUnitAt(word.length - 1);
  const hangulStart = 0xAC00;
  const hangulEnd = 0xD7A3;
  if (code < hangulStart || code > hangulEnd) return '$word로';
  final jong = (code - hangulStart) % 28;
  // 받침이 없거나 ㄹ(8)이면 `로`.
  return jong == 0 || jong == 8 ? '$word로' : '$word으로';
}
