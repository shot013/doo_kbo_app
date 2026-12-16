import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/storage/shared_preferences_provider.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/uuid.dart';
import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';
import '../../data/datasources/ask_record_local_data_source.dart';
import '../../data/datasources/ask_record_remote_data_source.dart';
import '../../data/repositories/ask_record_repository_impl.dart';
import '../../domain/entities/ask_outcome.dart';
import '../../domain/repositories/ask_record_repository.dart';
import '../../domain/usecases/ask_record_usecases.dart';
import 'ask_record_state.dart';

final askRecordRepositoryProvider = Provider<AskRecordRepository>((ref) {
  final usageLocal = ref.watch(usageEventLocalDataSourceProvider);
  return AskRecordRepositoryImpl(
    remote: AskRecordRemoteDataSourceImpl(ref.watch(dioProvider)),
    local: AskRecordLocalDataSourceImpl(ref.watch(sharedPreferencesProvider)),
    networkInfo: ref.watch(networkInfoProvider),
    installId: () => usageLocal.installId(generateUuidV4),
  );
});

final askRecordQuestionProvider = Provider<AskRecordQuestion>((ref) {
  return AskRecordQuestion(ref.watch(askRecordRepositoryProvider));
});

final getAskSuggestionsProvider = Provider<GetAskSuggestions>((ref) {
  return GetAskSuggestions(ref.watch(askRecordRepositoryProvider));
});

final rateAskAnswerProvider = Provider<RateAskAnswer>((ref) {
  return RateAskAnswer(ref.watch(askRecordRepositoryProvider));
});

/// 추천 질문과 답할 수 있는 시즌. 받지 못하면 저장소가 앱 목록을 준다.
final askSuggestionsProvider = FutureProvider.autoDispose<AskSuggestions>((
  ref,
) async {
  final result = await ref
      .read(getAskSuggestionsProvider)
      .call(const NoParams());
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
});

/// 질문을 어디서 보냈는지 (사용 지표 ask_submit의 source).
enum AskSource { typed, suggestion, retry }

/// 기록 질문 화면의 상태. 화면을 나가면 사라진다(질문 목록을 저장하지 않음, S6).
final askRecordProvider =
    NotifierProvider.autoDispose<AskRecordNotifier, AskRecordState>(
      AskRecordNotifier.new,
    );

class AskRecordNotifier extends Notifier<AskRecordState> {
  /// 이 시간이 지나도 답이 없으면 기다림 둘째 줄을 바꾼다 (예상도 04 ④).
  static const longWait = Duration(seconds: 8);

  Timer? _longWaitTimer;
  Timer? _countdownTimer;

  @override
  AskRecordState build() {
    ref.onDispose(_cancelTimers);
    final lock = ref
        .read(askRecordRepositoryProvider)
        .activeLock(ref.read(clockProvider)());
    if (lock == null) return const AskRecordState();
    return AskRecordState(
      view: AskLimitView(kind: lock.kind, secondsLeft: 0),
      lockKind: lock.kind,
    );
  }

  /// 질문을 보낸다. 기다리는 중이거나 잠겼거나 빈 질문이면 아무것도 하지 않는다.
  Future<void> send(String text, {AskSource source = AskSource.typed}) async {
    final question = text.trim();
    if (question.isEmpty || !state.canSend) return;
    if (state.isCountingDown && source != AskSource.retry) {
      // 1분 제한은 남은 시간 뒤 다시 보내기로만 보낸다.
      return;
    }

    final previous = state;
    _cancelTimers();
    state = AskRecordState(
      question: question,
      view: const AskWaitingView(),
      fill: previous.fill,
    );
    final tracker = ref.read(usageTrackerProvider)
      ..action('ask_submit', {'source': source.name});
    _longWaitTimer = Timer(longWait, () {
      if (state.view is AskWaitingView) {
        state = state.copyWith(view: const AskWaitingView(isLong: true));
      }
    });

    final result = await ref.read(askRecordQuestionProvider).call(question);
    if (!ref.mounted) return;
    _longWaitTimer?.cancel();

    switch (result) {
      case Ok(value: final AskReply reply):
        tracker.action('ask_answered', {'result': _resultName(reply)});
        state = state.copyWith(
          question: reply.question,
          view: AskReplyView(reply: reply),
        );
      case Ok(value: final AskLimited limited):
        tracker.action('ask_failed', {'reason': _limitName(limited.kind)});
        _showLimit(limited);
      case Err(:final failure) when failure is NetworkFailure:
        tracker.action('ask_failed', {'reason': 'offline'});
        // 보내지 않은 것으로 되돌리고, 쓴 글(또는 추천 질문)을 입력 줄에 채운다.
        state = previous.copyWith(
          isOffline: true,
          fill: AskFill(question, previous.fill.sequence + 1),
        );
      case Err():
        tracker.action('ask_failed', {'reason': 'error'});
        state = state.copyWith(view: const AskErrorView());
    }
  }

  /// 오류 카드의 다시 시도, 1분 제한의 다시 보내기.
  Future<void> retry() async {
    final question = state.question;
    if (question == null) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await send(question, source: AskSource.retry);
  }

  /// 질문 오른쪽 연필: 보낸 질문을 입력 줄에 다시 채운다.
  void editQuestion() {
    final question = state.question;
    if (question == null || !state.canSend) return;
    state = state.copyWith(fill: AskFill(question, state.fill.sequence + 1));
  }

  /// 답 하나에 한 번. 보내지 못하면 고른 표시를 되돌린다.
  Future<void> rate(AskRating rating) async {
    final view = state.view;
    if (view is! AskReplyView || view.rating != null) return;
    if (view.reply is AskOutOfScope) return;
    state = state.copyWith(view: view.copyWith(rating: rating));
    ref.read(usageTrackerProvider).action('ask_feedback', {
      'rating': rating.name,
      'result': _resultName(view.reply),
    });
    final result = await ref.read(rateAskAnswerProvider).call((
      answerId: view.reply.answerId,
      rating: rating,
    ));
    if (!ref.mounted) return;
    if (result is Err<void>) {
      final current = state.view;
      if (current is AskReplyView &&
          current.reply.answerId == view.reply.answerId) {
        state = state.copyWith(view: current.copyWith(clearRating: true));
      }
    }
  }

  void _showLimit(AskLimited limited) {
    if (limited.kind.locksInput) {
      final lock = AskLock(
        kind: limited.kind,
        until: ref.read(clockProvider)().add(limited.retryAfter),
      );
      ref.read(askRecordRepositoryProvider).saveLock(lock);
      state = state.copyWith(
        view: AskLimitView(kind: limited.kind, secondsLeft: 0),
        lockKind: limited.kind,
      );
      return;
    }
    final until = ref.read(clockProvider)().add(limited.retryAfter);
    state = state.copyWith(
      view: AskLimitView(
        kind: limited.kind,
        secondsLeft: limited.retryAfter.inSeconds,
      ),
    );
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = until.difference(ref.read(clockProvider)()).inMilliseconds;
      final seconds = left <= 0 ? 0 : (left / 1000).ceil();
      final view = state.view;
      if (view is! AskLimitView || view.kind != AskLimitKind.ipMinute) {
        timer.cancel();
        return;
      }
      state = state.copyWith(
        view: AskLimitView(kind: view.kind, secondsLeft: seconds),
      );
      if (seconds == 0) timer.cancel();
    });
  }

  void _cancelTimers() {
    _longWaitTimer?.cancel();
    _countdownTimer?.cancel();
  }

  static String _resultName(AskReply reply) => switch (reply) {
    AskAnswered() => 'answered',
    AskOutOfScope() => 'out_of_scope',
    AskNoRecord() => 'no_record',
  };

  static String _limitName(AskLimitKind kind) => switch (kind) {
    AskLimitKind.installDaily => 'install_daily',
    AskLimitKind.globalDaily => 'global_daily',
    AskLimitKind.ipMinute => 'ip_minute',
  };
}
