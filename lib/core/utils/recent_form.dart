/// 서버의 최근 경기 결과 코드('W'/'L'/'D')를 화면 글자 승·패·무로 바꾼다.
/// 모르는 값은 그대로 보인다 (KAN-152, 디자인 08).
String recentResultLabel(String code) => switch (code) {
  'W' => '승',
  'L' => '패',
  'D' => '무',
  _ => code,
};

/// 이긴 경기만 강조색으로 보이고 패·무는 같은 회색으로 보인다.
bool isWinResult(String code) => code == 'W';

/// 진 경기. 승패 칸에서 테두리만 그린다.
bool isLossResult(String code) => code == 'L';
