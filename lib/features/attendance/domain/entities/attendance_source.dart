import 'attendance_record.dart';

/// 직관 체크·해제를 어느 화면에서 했는지. Analytics `source` 값으로 쓴다.
enum AttendanceSource {
  gameSummary('summary'),
  addScreen('add_screen'),
  list('list'),

  /// 시즌 홈 오늘의 경기 카드의 직관 버튼 (KAN-153 B5).
  home('home');

  const AttendanceSource(this.value);

  final String value;

  /// 새 기록에 남길 추가 경로. 목록에서는 새로 추가하지 않고 되살리기만 하므로
  /// 경기 요약과 같이 둔다. 홈도 저장 형식(정책서 6.3)을 바꾸지 않으려고 경기
  /// 요약과 같이 두고, 어디서 했는지는 Analytics `source`로만 구분한다.
  AttendanceRecordSource get recordSource => this == addScreen
      ? AttendanceRecordSource.addScreen
      : AttendanceRecordSource.summary;
}
