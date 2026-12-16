import 'ask_outcome.dart';

/// 기록 질문 화면의 문구 가운데 서버 값에 따라 바뀌는 것 (예상도 06 문구 표).
/// 시즌은 앱에 박지 않고 서버의 seasonRange를 쓴다. 없으면 시즌 부분만 뺀다.
abstract final class AskCopy {
  static const questionMaxLength = 100;

  /// 첫 화면, 범위 밖 카드에 쓰는 "어디서 찾는지" 한 줄.
  static String scopeLine(String? seasonRange) {
    const sources = '순위, 타자·투수 기록, 경기 결과와 지금 선수 명단에서 찾아 드려요';
    return seasonRange == null ? sources : '$seasonRange의 $sources';
  }

  static String outOfScopeBody(String? seasonRange) =>
      '${scopeLine(seasonRange)}. 전망이나 의견, 타석별 기록은 아직 답하지 못해요.';

  static String noRecordBody(String? seasonRange) {
    const retry = '질문을 다르게 알아들었을 수도 있으니 선수 이름이나 조건을 바꿔 다시 물어보세요.';
    return seasonRange == null ? retry : '지금은 $seasonRange 기록만 있어요. $retry';
  }

  static String limitTitle(AskLimitKind kind) => switch (kind) {
    AskLimitKind.installDaily => '오늘 질문을 모두 썼어요',
    AskLimitKind.globalDaily => '오늘 준비한 답이 모두 나갔어요',
    AskLimitKind.ipMinute => '잠시 뒤에 다시 물어봐 주세요',
  };

  static String limitBody(AskLimitKind kind) => switch (kind) {
    AskLimitKind.installDaily => '하루에 20번까지 물어볼 수 있어요. 내일 다시 물어봐 주세요.',
    AskLimitKind.globalDaily => '많은 분이 질문해 주셨어요. 내일 다시 물어봐 주세요.',
    AskLimitKind.ipMinute => '질문을 잇달아 많이 보냈어요. 조금만 기다렸다가 다시 보내 주세요.',
  };

  /// 1분 제한의 남은 시간 버튼 글자.
  static String retryCountdown(int seconds) =>
      seconds > 0 ? '$seconds초 뒤에 다시 보낼 수 있어요' : '다시 보내기';

  /// 답 아래 "다른 질문" 3개: 추천 질문에서 방금 물은 것을 뺀다.
  static List<String> otherQuestions(
    List<String> suggestions,
    String? asked, {
    int count = 3,
  }) {
    final normalized = asked?.replaceAll(RegExp(r'\s+'), ' ').trim();
    return suggestions
        .where((question) => question != normalized)
        .take(count)
        .toList();
  }

  /// 입력 칸 아래 글자 수.
  static String counter(int length) => '$length/$questionMaxLength';
}
