enum GameStatus { scheduled, inProgress, finished, cancelled, postponed }

/// 경기 상태의 표시 글자 (KAN-179). 홈 카드·목록과 직관 기록이 같은 말을 쓴다.
extension GameStatusLabel on GameStatus {
  /// 예: `경기 예정`, `경기 중`, `경기 종료`, `경기 취소`, `경기 연기`
  String get label => switch (this) {
    GameStatus.scheduled => '경기 예정',
    GameStatus.inProgress => '경기 중',
    GameStatus.finished => '경기 종료',
    GameStatus.cancelled => '경기 취소',
    GameStatus.postponed => '경기 연기',
  };
}
