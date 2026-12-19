enum RecordCategory {
  batting(tabLabel: '타자', rankingTitle: '타율 순위'),
  pitching(tabLabel: '투수', rankingTitle: '평균자책 순위');

  const RecordCategory({required this.tabLabel, required this.rankingTitle});

  /// 기록 탭 위쪽 면의 나눔 버튼 글자.
  final String tabLabel;

  /// 표 위 제목. 서버가 이 기록 순으로 준다.
  final String rankingTitle;
}
