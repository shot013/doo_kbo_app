import 'package:equatable/equatable.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/utils/date_label.dart';

/// 이 구단 입장에서의 방향 (KAN-113 명세 v1 `direction`).
enum MovementDirection { incoming, stay, outgoing }

/// 이동 구분 (KAN-113 명세 v1, KAN-123 명세 v1.2 `type`). 모르는 값은 [other].
enum MovementType {
  fa,
  trade,
  secondDraft,
  compensation,
  release,
  voluntaryRetire,
  military,
  registration,
  reinstatement,
  rehab,

  /// FA 자격취득 (KAN-123 명세 v1.3). 이동이 아니라 수에 세지 않고 따로 묶는다.
  faEligible,
  other,
}

/// 전력 보강 현황의 종류 칩 (킥오프 2031617 3장). [all]은 모든 이동.
enum MovementKind {
  all('모든 이동'),
  fa('FA'),
  trade('트레이드'),
  draftAndCompensation('드래프트·보상'),
  release('방출'),
  military('군 입대'),
  rehab('치료·재활'),
  registration('등록·복귀');

  const MovementKind(this.label);

  final String label;

  bool matches(PlayerMovement m) => switch (this) {
    MovementKind.all => true,
    MovementKind.fa =>
      m.type == MovementType.fa || m.type == MovementType.faEligible,
    MovementKind.trade => m.type == MovementType.trade,
    MovementKind.draftAndCompensation =>
      m.type == MovementType.secondDraft || m.type == MovementType.compensation,
    MovementKind.release =>
      m.type == MovementType.release || m.type == MovementType.voluntaryRetire,
    MovementKind.military => m.type == MovementType.military,
    MovementKind.rehab => m.type == MovementType.rehab,
    MovementKind.registration =>
      m.type == MovementType.registration ||
          m.type == MovementType.reinstatement,
  };
}

/// 배지 색의 갈래: 영입(초록), 잔류(금색), FA 자격(파랑), 그 밖(회색).
/// 배지 색의 뜻 (KAN-179 리뷰 1차 반영 규칙): 들어옴, 남음, 다른 팀으로 나감,
/// 그 밖(방출·은퇴·입대·재활), FA 자격.
enum MovementTone { incoming, stay, outgoing, faEligible, neutral }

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
    this.category,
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

  /// 주요 이동(FA, 트레이드, 2차 드래프트, 보상선수). 화면 구분에는 쓰지 않는다.
  final bool major;

  /// 신인 지명권 트레이드의 "2027 신인드래프트 3R" 같은 설명. 보통 null.
  final String? detail;

  /// KBO 항목 이름 그대로. 예: `웨이버`, `소속선수 추가 등록` (명세 v1.2).
  /// 예전 응답에는 없어 null일 수 있다.
  final String? category;

  /// 영입·잔류·이탈 수에 세는 항목. 치료·재활은 팀을 떠나는 일이 아니라
  /// 이탈 목록에만 보이고 세지 않는다.
  bool get counted =>
      direction != null &&
      type != MovementType.rehab &&
      type != MovementType.faEligible;

  bool get isFaEligible => type == MovementType.faEligible;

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
    MovementType.registration => '등록',
    MovementType.reinstatement => '복귀',
    MovementType.rehab => '치료·재활',
    MovementType.faEligible => 'FA 자격',
    MovementType.other => '이동',
  };

  MovementTone get tone => isFaEligible
      ? MovementTone.faEligible
      : switch (direction) {
          MovementDirection.incoming => MovementTone.incoming,
          MovementDirection.stay => MovementTone.stay,
          MovementDirection.outgoing => switch (type) {
            MovementType.fa ||
            MovementType.trade ||
            MovementType.secondDraft ||
            MovementType.compensation => MovementTone.outgoing,
            _ => MovementTone.neutral,
          },
          null => MovementTone.neutral,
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

  /// 전력 보강 현황 줄에서 이름 옆 흐린 글자. 예: `투수`, 신인 지명권은
  /// `2027 신인드래프트 3R` (KAN-179 예상도 stove-*). 없으면 null.
  String? get nameNote {
    final note = detail ?? position;
    return note == null || note.isEmpty ? null : note;
  }

  /// 전력 보강 현황 줄 아랫줄. 구단별 보기는 [teamViewCaption], 전체 보기는
  /// [leagueViewCaption] 뒤에 날짜. 예: `KT에서 이적 · 12.04`, `12.04`.
  String listCaption({required bool league}) {
    final caption = league ? leagueViewCaption : teamViewCaption;
    return caption.isEmpty ? dateText : '$caption · $dateText';
  }

  String get teamName => kboTeamVisibleName(teamCode);

  String? get otherTeamName =>
      otherTeamCode == null ? null : kboTeamVisibleName(otherTeamCode!);

  String get _faEligibleText {
    final c = category;
    return c == null || c.isEmpty ? 'FA 자격취득' : c;
  }

  /// KBO 항목 이름이 없으면 배지 이름.
  String get _categoryText {
    final c = category;
    return c == null || c.isEmpty ? typeLabel : c;
  }

  /// 구단별 보기 아랫줄. 예: `KT에서 이적`, `재계약`, `NC로 이적`. 상대 구단이
  /// 없으면 KBO 항목 이름(`자유계약선수`, `소속선수 추가 등록`). 항목 이름을
  /// 모르는 이탈은 배지로 충분해 빈 문자열.
  String get teamViewCaption {
    if (isFaEligible) return _faEligibleText;
    final other = otherTeamName;
    final c = category;
    final hasCategory = c != null && c.isNotEmpty;
    return switch (direction) {
      MovementDirection.incoming =>
        other != null ? '$other에서 이적' : (hasCategory ? c : '영입'),
      MovementDirection.stay => '재계약',
      MovementDirection.outgoing =>
        other != null ? '${withRo(other)} 이적' : (hasCategory ? c : ''),
      null => '잔류·이적 확인 중',
    };
  }

  /// 전체 보기 아랫줄. 예: `키움 → 롯데`, `LG 재계약`, `KIA 웨이버`.
  String get leagueViewCaption {
    if (isFaEligible) return '$teamName $_faEligibleText';
    final other = otherTeamName;
    final c = category;
    final hasCategory = c != null && c.isNotEmpty;
    return switch (direction) {
      MovementDirection.incoming =>
        other != null
            ? '$other → $teamName'
            : '$teamName ${hasCategory ? c : '영입'}',
      MovementDirection.stay => '$teamName 재계약',
      MovementDirection.outgoing =>
        other == null ? '$teamName $_categoryText' : '$teamName → $other',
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
    category,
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
