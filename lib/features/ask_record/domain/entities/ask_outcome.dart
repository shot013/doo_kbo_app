import 'package:equatable/equatable.dart';

import 'ask_table.dart';

/// 서버가 정한 횟수 제한 종류 (KAN-164 429 응답의 limit).
enum AskLimitKind {
  /// 설치 하루 20번. 서버가 알려 준 시각까지 입력 줄을 잠근다.
  installDaily,

  /// 전체 하루 500번. 잠그는 방식은 [installDaily]와 같고 문구만 다르다.
  globalDaily,

  /// IP 1분 5번. 잠그지 않고 남은 시간 뒤 같은 질문을 다시 보낸다.
  ipMinute;

  bool get locksInput => this != ipMinute;
}

/// 질문 하나를 보낸 결과. 오류·오프라인은 `Err(AppFailure)`로 따로 온다.
sealed class AskOutcome extends Equatable {
  const AskOutcome();
}

/// 서버가 답한 경우. [answerId]로 평가를 보낸다.
sealed class AskReply extends AskOutcome {
  const AskReply({
    required this.answerId,
    required this.question,
    required this.seasonRange,
  });

  final String answerId;

  /// 서버가 공백을 정리한 질문.
  final String question;

  /// 답할 수 있는 시즌 글자(예: "2026 시즌"). 서버가 못 주면 null.
  final String? seasonRange;
}

final class AskAnswered extends AskReply {
  const AskAnswered({
    required super.answerId,
    required super.question,
    required super.seasonRange,
    required this.answer,
    required this.basis,
    required this.table,
  });

  /// 한두 문장 답.
  final String answer;

  /// 표 제목 오른쪽 기준 글자(예: "2026 정규시즌 기준"). 없으면 배지를 숨긴다.
  final String? basis;

  final AskTable table;

  @override
  List<Object?> get props => [
    answerId,
    question,
    seasonRange,
    answer,
    basis,
    table,
  ];
}

/// 열어 둔 기록으로 답할 수 없는 질문.
final class AskOutOfScope extends AskReply {
  const AskOutOfScope({
    required super.answerId,
    required super.question,
    required super.seasonRange,
  });

  @override
  List<Object?> get props => [answerId, question, seasonRange];
}

/// 조건에 맞는 기록이 0줄이거나 없는 시즌을 물은 경우.
final class AskNoRecord extends AskReply {
  const AskNoRecord({
    required super.answerId,
    required super.question,
    required super.seasonRange,
  });

  @override
  List<Object?> get props => [answerId, question, seasonRange];
}

/// 횟수 초과. 서버는 질문을 기록하지 않는다.
final class AskLimited extends AskOutcome {
  const AskLimited({required this.kind, required this.retryAfter});

  final AskLimitKind kind;

  /// 다시 보낼 수 있을 때까지의 시간.
  final Duration retryAfter;

  @override
  List<Object?> get props => [kind, retryAfter];
}

enum AskRating { good, bad }

/// 첫 화면의 추천 질문과 답할 수 있는 시즌.
final class AskSuggestions extends Equatable {
  const AskSuggestions({required this.questions, required this.seasonRange});

  final List<String> questions;
  final String? seasonRange;

  @override
  List<Object?> get props => [questions, seasonRange];
}

/// 하루 횟수를 다 써 입력 줄을 잠근 상태. 화면을 나갔다 와도 [until]까지 유지한다.
final class AskLock extends Equatable {
  const AskLock({required this.kind, required this.until});

  final AskLimitKind kind;
  final DateTime until;

  bool isActiveAt(DateTime now) => now.isBefore(until);

  @override
  List<Object?> get props => [kind, until];
}
