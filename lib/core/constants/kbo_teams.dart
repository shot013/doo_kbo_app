import '../utils/team_name.dart';

final class KboTeam {
  const KboTeam(this.code, this.name);

  final String code;
  final String name;

  /// 화면에 보이는 짧은 팀명 (정책서 4.4 표시명). 예: 두산 베어스 -> 두산
  String get visibleName => shortTeamName(name);
}

/// 팀 코드의 표시명. 모르는 코드는 코드를 그대로 보인다.
String kboTeamVisibleName(String code) {
  for (final team in kKboTeams) {
    if (team.code == code) return team.visibleName;
  }
  return code;
}

/// 구단 정식 이름. 예: `LG` → `LG 트윈스`. 모르는 코드는 그대로.
String kboTeamName(String code) {
  for (final team in kKboTeams) {
    if (team.code == code) return team.name;
  }
  return code;
}

/// KBO 10개 구단. 코드는 [lib/core/widgets/team_logo.dart]의 자산 맵과 일치해야 한다.
const List<KboTeam> kKboTeams = [
  KboTeam('KT', 'kt wiz'),
  KboTeam('SS', '삼성 라이온즈'),
  KboTeam('LG', 'LG 트윈스'),
  KboTeam('HT', 'KIA 타이거즈'),
  KboTeam('OB', '두산 베어스'),
  KboTeam('HH', '한화 이글스'),
  KboTeam('NC', 'NC 다이노스'),
  KboTeam('LT', '롯데 자이언츠'),
  KboTeam('SK', 'SSG 랜더스'),
  KboTeam('WO', '키움 히어로즈'),
];

/// MY팀을 고르는 칸의 팀 순서 (KAN-179 리뷰 1차 반영 규칙). 지금은 홈 고르기
/// 칸에서 쓰고, MY팀 시트는 시트 개편 때 같은 순서로 맞춘다.
const List<String> kMyTeamPickOrder = [
  'LG',
  'OB',
  'HT',
  'SS',
  'LT',
  'HH',
  'SK',
  'NC',
  'KT',
  'WO',
];
