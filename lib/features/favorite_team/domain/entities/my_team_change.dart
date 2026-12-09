import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/utils/korean_particle.dart';

/// 팀 화면 별 버튼으로 MY팀을 바꾼 일. 스낵바 문구와 되돌리기 값을 함께 든다
/// (KAN-152, 디자인 08 ②).
class MyTeamChange {
  const MyTeamChange({required this.previous, required this.next});

  /// 바꾸기 전 MY팀 코드. 없었으면 null.
  final String? previous;

  /// 바꾼 뒤 MY팀 코드. 해제했으면 null.
  final String? next;

  /// 예: `MY팀을 LG로 정했어요`, `MY팀을 두산에서 LG로 바꿨어요`,
  /// `MY팀을 해제했어요`.
  String get message {
    final next = this.next;
    final previous = this.previous;
    if (next == null) return 'MY팀을 해제했어요';
    final nextName = withRo(kboTeamVisibleName(next));
    if (previous == null) return 'MY팀을 $nextName 정했어요';
    return 'MY팀을 ${kboTeamVisibleName(previous)}에서 $nextName 바꿨어요';
  }
}
