import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/providers/clock_provider.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_outcome.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_table.dart';
import 'package:jikgwan/features/ask_record/domain/repositories/ask_record_repository.dart';
import 'package:jikgwan/features/ask_record/presentation/providers/ask_record_providers.dart';
import 'package:jikgwan/features/ask_record/presentation/screens/ask_record_screen.dart';
import 'package:jikgwan/features/ask_record/presentation/widgets/ask_cards.dart';
import 'package:jikgwan/features/ask_record/presentation/widgets/ask_input_bar.dart';
import 'package:jikgwan/features/usage_metrics/presentation/providers/usage_metrics_providers.dart';
import 'package:jikgwan/features/usage_metrics/presentation/usage_tracker.dart';

class _RecordingTracker extends UsageTracker {
  _RecordingTracker() : super.disabled();

  final actions = <String>[];
  final tabs = <String>[];

  @override
  void tab(String name) => tabs.add(name);

  @override
  void action(String name, [Map<String, Object?>? params]) =>
      actions.add('$name:${params?.values.join(',')}');
}

class _FakeRepository implements AskRecordRepository {
  final asked = <String>[];
  final rated = <AskRating>[];
  final _answers = <Completer<Result<AskOutcome>>>[];
  Result<void> rateResult = const Ok(null);
  AskLock? lock;

  /// 다음 질문의 결과. 바로 돌려줄 때.
  Result<AskOutcome>? next;

  @override
  Future<Result<AskOutcome>> ask(String question) {
    asked.add(question);
    final now = next;
    if (now != null) return Future.value(now);
    final completer = Completer<Result<AskOutcome>>();
    _answers.add(completer);
    return completer.future;
  }

  void complete(Result<AskOutcome> result) =>
      _answers.removeAt(0).complete(result);

  @override
  Future<Result<AskSuggestions>> getSuggestions() async => const Ok(
    AskSuggestions(
      questions: ['홈런 1위는 누구야?', '정규시즌 순위 알려줘', '도루가 가장 많은 선수는?', '세이브 1위는?'],
      seasonRange: '2026 시즌',
    ),
  );

  @override
  Future<Result<void>> rate(String answerId, AskRating rating) async {
    rated.add(rating);
    return rateResult;
  }

  @override
  AskLock? activeLock(DateTime now) =>
      lock != null && lock!.isActiveAt(now) ? lock : null;

  @override
  void saveLock(AskLock lock) => this.lock = lock;
}

const _answer = AskAnswered(
  answerId: 'a1',
  question: '홈런 1위는 누구야?',
  seasonRange: '2026 시즌',
  answer: '2026 시즌 홈런 1위는 삼성 디아즈 선수예요.',
  basis: '2026 시즌 기준',
  table: AskTable(
    columns: [
      AskColumn(label: '선수', type: AskColumnType.text),
      AskColumn(label: '팀', type: AskColumnType.text),
      AskColumn(label: '홈런', type: AskColumnType.number),
    ],
    rows: [
      ['디아즈', '삼성', '44'],
      ['데이비슨', 'NC', '36'],
    ],
    hasMore: true,
  ),
);

late _FakeRepository _repository;
late _RecordingTracker _tracker;
var _now = DateTime.utc(2026, 12, 16, 12);

late GoRouter _router;

/// 앱처럼 HOME 탭에서 앱바 버튼으로 들어온 상태를 만든다 (KAN-171).
Future<void> _pump(WidgetTester tester) async {
  _router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const Scaffold(body: Text('HOME 탭')),
      ),
      GoRoute(
        path: '/records',
        name: 'records',
        builder: (context, state) => const Scaffold(body: Text('기록 탭')),
      ),
      GoRoute(
        path: AskRecordScreen.routePath,
        name: AskRecordScreen.routeName,
        builder: (context, state) => const AskRecordScreen(),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        askRecordRepositoryProvider.overrideWithValue(_repository),
        usageTrackerProvider.overrideWithValue(_tracker),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: MaterialApp.router(routerConfig: _router),
    ),
  );
  await tester.pumpAndSettle();
  unawaited(_router.pushNamed<void>(AskRecordScreen.routeName));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

Future<void> _tapSend(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('질문 보내기'));
  await tester.pump();
}

void main() {
  setUp(() {
    _repository = _FakeRepository();
    _tracker = _RecordingTracker();
    _now = DateTime.utc(2026, 12, 16, 12);
  });

  testWidgets(
    'first screen shows the AI notice, season scope and suggestions',
    (tester) async {
      await _pump(tester);

      expect(
        find.textContaining('생성형 AI가 답해요', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('무엇이 궁금한가요?'), findsOneWidget);
      expect(find.textContaining('2026 시즌의 순위'), findsOneWidget);
      expect(find.text('홈런 1위는 누구야?'), findsOneWidget);
      expect(find.text('0/100'), findsOneWidget);
    },
  );

  testWidgets(
    'send is off for blank text and the question waits, then answers',
    (tester) async {
      await _pump(tester);

      await _type(tester, '   ');
      await _tapSend(tester);
      expect(_repository.asked, isEmpty);

      await _type(tester, '홈런 1위는 누구야?');
      expect(find.text('11/100'), findsOneWidget);
      await _tapSend(tester);

      expect(_repository.asked, ['홈런 1위는 누구야?']);
      expect(find.text('기록을 찾고 있어요'), findsOneWidget);
      expect(find.text(AskInputBar.waitingHint), findsOneWidget);
      // 기다리는 동안 다시 보내지 않고, 고쳐 쓰기도 숨긴다.
      await tester.tap(find.bySemanticsLabel('질문 보내기'));
      expect(_repository.asked, hasLength(1));
      expect(find.text('질문 고쳐 쓰기'), findsNothing);

      await tester.pump(const Duration(seconds: 8));
      expect(find.text(AskWaitingCard.longWait), findsOneWidget);

      _repository.complete(const Ok(_answer));
      await tester.pumpAndSettle();

      expect(find.text('근거 기록'), findsOneWidget);
      expect(find.text('2026 시즌 기준'), findsOneWidget);
      expect(find.text('디아즈'), findsOneWidget);
      expect(find.text(AskAnswerCard.moreRows), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('다른 질문'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('다른 질문'), findsOneWidget);
      expect(_tracker.actions, ['ask_submit:typed', 'ask_answered:answered']);
    },
  );

  testWidgets('rating is once, and 이상해요 offers the record tab', (tester) async {
    _repository.next = const Ok(_answer);
    await _pump(tester);
    await tester.tap(find.text('홈런 1위는 누구야?'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('이상해요'));
    await tester.tap(find.text('이상해요'));
    await tester.pumpAndSettle();
    expect(find.text(AskRatingButtons.thanks), findsOneWidget);
    expect(_repository.rated, [AskRating.bad]);

    await tester.tap(find.text('도움 됐어요'), warnIfMissed: false);
    expect(_repository.rated, [AskRating.bad]);
    expect(_tracker.actions, contains('ask_feedback:bad,answered'));

    // HOME에서 들어왔어도 기록 탭을 연다 (KAN-171).
    await tester.ensureVisible(find.text(AskRatingButtons.openRecords));
    await tester.tap(find.text(AskRatingButtons.openRecords));
    await tester.pumpAndSettle();
    expect(find.text('기록 탭'), findsOneWidget);
    expect(find.text('HOME 탭'), findsNothing);
    // 기록 탭을 먼저 세어 0초짜리 HOME 진입이 끼지 않게 한다.
    expect(_tracker.tabs, ['records']);
  });

  testWidgets('back returns to the tab it was opened from', (tester) async {
    await _pump(tester);
    expect(find.byType(AskRecordScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('HOME 탭'), findsOneWidget);
  });

  testWidgets('a failed rating is undone', (tester) async {
    _repository
      ..next = const Ok(_answer)
      ..rateResult = const Err(ServerFailure());
    await _pump(tester);
    await tester.tap(find.text('홈런 1위는 누구야?'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('도움 됐어요'));
    await tester.tap(find.text('도움 됐어요'));
    await tester.pumpAndSettle();
    expect(find.text('이 답이 도움이 됐나요?'), findsOneWidget);
  });

  testWidgets('out of scope shows the scope and three ways to ask', (
    tester,
  ) async {
    _repository.next = const Ok(
      AskOutOfScope(answerId: 'a', question: '올해 우승은?', seasonRange: '2026 시즌'),
    );
    await _pump(tester);
    await _type(tester, '올해 우승은?');
    await _tapSend(tester);
    await tester.pumpAndSettle();

    expect(find.text('야구 기록만 답할 수 있어요'), findsOneWidget);
    expect(find.text('이렇게 물어보세요'), findsOneWidget);
    expect(find.text('이 답이 도움이 됐나요?'), findsNothing);
    expect(_tracker.actions.last, 'ask_answered:out_of_scope');
  });

  testWidgets('no record keeps the rating buttons with its own question', (
    tester,
  ) async {
    _repository.next = const Ok(
      AskNoRecord(answerId: 'a', question: '홈런 60개?', seasonRange: '2026 시즌'),
    );
    await _pump(tester);
    await _type(tester, '홈런 60개?');
    await _tapSend(tester);
    await tester.pumpAndSettle();

    expect(find.text('조건에 맞는 기록이 없어요'), findsOneWidget);
    expect(find.textContaining('지금은 2026 시즌 기록만 있어요'), findsOneWidget);
    expect(find.text('이 결과가 맞는 것 같나요?'), findsOneWidget);
  });

  testWidgets('daily limit locks the input and stays locked on reopening', (
    tester,
  ) async {
    _repository.next = const Ok(
      AskLimited(
        kind: AskLimitKind.installDaily,
        retryAfter: Duration(hours: 3),
      ),
    );
    await _pump(tester);
    await _type(tester, '두산 팀 타율 알려줘');
    await _tapSend(tester);
    await tester.pumpAndSettle();

    expect(find.text('오늘 질문을 모두 썼어요'), findsOneWidget);
    expect(find.text(AskInputBar.lockedHint), findsOneWidget);
    expect(find.text('질문 고쳐 쓰기'), findsNothing);
    expect(_tracker.actions.last, 'ask_failed:install_daily');
    expect(_repository.lock?.until, _now.add(const Duration(hours: 3)));

    // 다시 들어오면 잠긴 채로 연다.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester);
    expect(find.text('오늘 질문을 모두 썼어요'), findsOneWidget);
    expect(find.text(AskInputBar.lockedHint), findsOneWidget);

    // 시간이 지나면 풀린다.
    _now = _now.add(const Duration(hours: 3));
    await tester.pumpWidget(const SizedBox());
    await _pump(tester);
    expect(find.text('무엇이 궁금한가요?'), findsOneWidget);
  });

  testWidgets('minute limit counts down and then re-sends the same question', (
    tester,
  ) async {
    _repository.next = const Ok(
      AskLimited(kind: AskLimitKind.ipMinute, retryAfter: Duration(seconds: 3)),
    );
    await _pump(tester);
    await _type(tester, '두산 팀 타율 알려줘');
    await _tapSend(tester);
    await tester.pumpAndSettle();

    expect(find.text('3초 뒤에 다시 보낼 수 있어요'), findsOneWidget);
    expect(find.text(AskInputBar.defaultHint), findsOneWidget);

    _now = _now.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('다시 보내기'), findsOneWidget);

    _repository.next = const Ok(_answer);
    await tester.tap(find.text('다시 보내기'));
    await tester.pumpAndSettle();
    expect(_repository.asked, ['두산 팀 타율 알려줘', '두산 팀 타율 알려줘']);
    expect(find.text('근거 기록'), findsOneWidget);
    expect(_tracker.actions, contains('ask_submit:retry'));
  });

  testWidgets('while counting down a typed question is kept, not sent', (
    tester,
  ) async {
    _repository.next = const Ok(
      AskLimited(
        kind: AskLimitKind.ipMinute,
        retryAfter: Duration(seconds: 30),
      ),
    );
    await _pump(tester);
    await _type(tester, '두산 팀 타율 알려줘');
    await _tapSend(tester);
    await tester.pumpAndSettle();

    await _type(tester, '세이브 1위는?');
    await _tapSend(tester);
    await tester.pump();

    expect(_repository.asked, ['두산 팀 타율 알려줘']);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, '세이브 1위는?');
    expect(find.text('30초 뒤에 다시 보낼 수 있어요'), findsOneWidget);
  });

  testWidgets('an error offers retry with the same question', (tester) async {
    _repository.next = const Err(ServerFailure());
    await _pump(tester);
    await _type(tester, '정규시즌 1위 팀은?');
    await _tapSend(tester);
    await tester.pumpAndSettle();

    expect(find.text('지금은 답을 만들지 못했어요'), findsOneWidget);
    expect(_tracker.actions.last, 'ask_failed:error');

    _repository.next = const Ok(_answer);
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(_repository.asked, ['정규시즌 1위 팀은?', '정규시즌 1위 팀은?']);
  });

  testWidgets('offline keeps the typed question and shows a notice', (
    tester,
  ) async {
    _repository.next = const Err(NetworkFailure());
    await _pump(tester);
    await tester.tap(find.text('정규시즌 순위 알려줘'));
    await tester.pumpAndSettle();

    expect(find.text(AskOfflineBanner.message), findsOneWidget);
    expect(find.text('무엇이 궁금한가요?'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, '정규시즌 순위 알려줘');
    expect(_tracker.actions.last, 'ask_failed:offline');
  });

  testWidgets('rewrite button puts the question back in the input', (
    tester,
  ) async {
    _repository.next = const Ok(_answer);
    await _pump(tester);
    await tester.tap(find.text('홈런 1위는 누구야?'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('질문 고쳐 쓰기'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, '홈런 1위는 누구야?');
  });

  testWidgets('input stops at 100 characters', (tester) async {
    await _pump(tester);
    await _type(tester, '가' * 120);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text.length, 100);
    expect(find.text('100/100'), findsOneWidget);
  });
}
