import 'package:equatable/equatable.dart';

import '../../domain/entities/ask_outcome.dart';

/// 질문 아래에 보이는 것.
sealed class AskView extends Equatable {
  const AskView();
}

/// 첫 화면(안내, 범위, 추천 질문).
final class AskStartView extends AskView {
  const AskStartView();

  @override
  List<Object?> get props => const [];
}

final class AskWaitingView extends AskView {
  const AskWaitingView({this.isLong = false});

  /// 8초가 지나 "조금 더 걸리고 있어요"로 바꿨는지.
  final bool isLong;

  @override
  List<Object?> get props => [isLong];
}

/// 서버가 답한 경우(답, 범위 밖, 기록 없음).
final class AskReplyView extends AskView {
  const AskReplyView({required this.reply, this.rating});

  final AskReply reply;

  /// 고른 평가. null이면 아직 고르지 않음.
  final AskRating? rating;

  AskReplyView copyWith({AskRating? rating, bool clearRating = false}) =>
      AskReplyView(
        reply: reply,
        rating: clearRating ? null : rating ?? this.rating,
      );

  @override
  List<Object?> get props => [reply, rating];
}

final class AskLimitView extends AskView {
  const AskLimitView({required this.kind, required this.secondsLeft});

  final AskLimitKind kind;

  /// 1분 제한의 남은 초. 0이면 다시 보내기를 켠다.
  final int secondsLeft;

  @override
  List<Object?> get props => [kind, secondsLeft];
}

final class AskErrorView extends AskView {
  const AskErrorView();

  @override
  List<Object?> get props => const [];
}

/// 입력 줄에 글을 채우라는 요청. [sequence]가 바뀔 때마다 화면이 한 번 채운다.
final class AskFill extends Equatable {
  const AskFill(this.text, this.sequence);

  static const none = AskFill('', 0);

  final String text;
  final int sequence;

  @override
  List<Object?> get props => [text, sequence];
}

final class AskRecordState extends Equatable {
  const AskRecordState({
    this.question,
    this.view = const AskStartView(),
    this.lockKind,
    this.isOffline = false,
    this.fill = AskFill.none,
  });

  /// 답 위에 보이는 보낸 질문. 첫 화면과 잠긴 채 연 화면에서는 null.
  final String? question;

  final AskView view;

  /// 하루 횟수를 다 써 입력 줄이 잠긴 경우의 종류.
  final AskLimitKind? lockKind;

  /// 보내기를 눌렀을 때 오프라인이었는지. 다음에 보내기가 되면 사라진다.
  final bool isOffline;

  final AskFill fill;

  bool get isWaiting => view is AskWaitingView;

  bool get isLocked => lockKind != null;

  bool get canSend => !isWaiting && !isLocked;

  /// 1분 제한의 남은 시간을 세는 중. 입력 줄은 잠그지 않고 보내기만 막는다(예상도 03 ④).
  bool get isCountingDown {
    final view = this.view;
    return view is AskLimitView &&
        view.kind == AskLimitKind.ipMinute &&
        view.secondsLeft > 0;
  }

  /// 입력 줄의 보내기 버튼과 추천 질문으로 지금 보낼 수 있는지.
  bool get canSubmit => canSend && !isCountingDown;

  /// 질문 오른쪽 연필. 기다리는 중과 잠긴 동안에는 숨긴다.
  bool get showsEdit => question != null && canSend;

  AskRecordState copyWith({
    String? question,
    AskView? view,
    AskLimitKind? lockKind,
    bool? isOffline,
    AskFill? fill,
  }) => AskRecordState(
    question: question ?? this.question,
    view: view ?? this.view,
    lockKind: lockKind ?? this.lockKind,
    isOffline: isOffline ?? this.isOffline,
    fill: fill ?? this.fill,
  );

  @override
  List<Object?> get props => [question, view, lockKind, isOffline, fill];
}
