import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';
import '../../domain/entities/ask_copy.dart';
import '../../domain/entities/ask_outcome.dart';
import '../providers/ask_record_providers.dart';
import '../providers/ask_record_state.dart';
import '../widgets/ask_ai_notice.dart';
import '../widgets/ask_cards.dart';
import '../widgets/ask_input_bar.dart';
import '../widgets/ask_suggestion_list.dart';

/// 기록 질문 (KAN-166, 정책서 5.5, 킥오프 5603329, 예상도
/// figma-sample/ask-record-workflow/design/ 01~06). 질문 하나에 답 하나이고,
/// 화면을 나가면 질문과 답은 사라진다.
class AskRecordScreen extends ConsumerStatefulWidget {
  const AskRecordScreen({super.key});

  static const routeName = 'askRecord';

  /// 하단 탭 밖의 최상위 경로. 다섯 탭 공통 앱바의 "AI 질문" 버튼으로 연다
  /// (KAN-171). 화면 지표 이름이 [routeName]이라 이름은 2.5.0 그대로다.
  static const routePath = '/ask-record';

  static const maxStartSuggestions = 5;

  @override
  ConsumerState<AskRecordScreen> createState() => _AskRecordScreenState();
}

class _AskRecordScreenState extends ConsumerState<AskRecordScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _questionKey = GlobalKey();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  AskRecordNotifier get _notifier => ref.read(askRecordProvider.notifier);

  void _send(String text, {AskSource source = AskSource.typed}) {
    if (text.trim().isEmpty || !ref.read(askRecordProvider).canSubmit) return;
    _input.clear();
    _focus.unfocus();
    unawaited(_notifier.send(text, source: source));
  }

  /// 어느 탭에서 들어왔든 기록 탭을 연다 (KAN-171).
  ///
  /// `go`가 이 화면을 pop으로 내리면 지표가 먼저 들어온 탭(예: home)으로
  /// 돌아온 것으로 세고 그 뒤에 기록 탭을 센다. 머문 시간 0인 진입이 끼지 않도록
  /// 기록 탭을 먼저 센다(이전 화면 askRecord). 뒤따르는 같은 화면 진입은
  /// 트래커가 한 번만 센다.
  void _openRecords() {
    ref.read(usageTrackerProvider).tab('records');
    context.goNamed('records');
  }

  /// 새 상태가 오면 질문이 화면 맨 위에 오도록 올린다(AI 안내는 위로 밀려남).
  void _scrollToQuestion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _questionKey.currentContext;
      if (target == null || !target.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(askRecordProvider, (previous, next) {
      if (previous?.fill != next.fill && next.fill.sequence > 0) {
        _input.value = TextEditingValue(
          text: next.fill.text,
          selection: TextSelection.collapsed(offset: next.fill.text.length),
        );
        _focus.requestFocus();
      }
      if (previous?.view.runtimeType != next.view.runtimeType &&
          next.question != null) {
        _scrollToQuestion();
      }
    });
    final state = ref.watch(askRecordProvider);
    final suggestions = ref.watch(askSuggestionsProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('기록 질문')),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _focus.unfocus,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  const HeroPanel(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
                    child: AskAiNotice(),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _content(state, suggestions),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (state.isOffline)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: AskOfflineBanner(),
            ),
          AskInputBar(
            controller: _input,
            focusNode: _focus,
            enabled: state.canSend,
            canSubmit: state.canSubmit,
            hintText: state.isLocked
                ? AskInputBar.lockedHint
                : state.isWaiting
                ? AskInputBar.waitingHint
                : AskInputBar.defaultHint,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  List<Widget> _content(AskRecordState state, AskSuggestions? suggestions) {
    final questions = suggestions?.questions ?? const <String>[];
    final question = state.question;
    final others = AskCopy.otherQuestions(questions, question);

    Widget suggestionList(String title, List<String> items) =>
        AskSuggestionList(
          title: title,
          questions: items,
          onSelect: (q) => _send(q, source: AskSource.suggestion),
        );

    final view = state.view;
    if (view is AskStartView) {
      return [
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            '무엇이 궁금한가요?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            AskCopy.scopeLine(suggestions?.seasonRange),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 24),
        suggestionList(
          '추천 질문',
          questions.take(AskRecordScreen.maxStartSuggestions).toList(),
        ),
      ];
    }

    return [
      if (question != null) ...[
        AskQuestionHeader(
          key: _questionKey,
          question: question,
          onEdit: state.showsEdit ? _notifier.editQuestion : null,
        ),
        const SizedBox(height: 16),
      ],
      ...switch (view) {
        AskStartView() => const <Widget>[],
        AskWaitingView(:final isLong) => [AskWaitingCard(isLong: isLong)],
        AskReplyView(reply: final AskAnswered answer, :final rating) => [
          AskAnswerCard(
            answer: answer,
            rating: rating,
            onRate: (r) => unawaited(_notifier.rate(r)),
            onOpenRecords: _openRecords,
          ),
          const SizedBox(height: 24),
          suggestionList('다른 질문', others),
        ],
        AskReplyView(reply: final AskOutOfScope reply) => [
          AskNoticeCard(
            title: '야구 기록만 답할 수 있어요',
            body: AskCopy.outOfScopeBody(reply.seasonRange),
          ),
          const SizedBox(height: 24),
          suggestionList('이렇게 물어보세요', others),
        ],
        AskReplyView(reply: final AskNoRecord reply, :final rating) => [
          AskNoticeCard(
            title: '조건에 맞는 기록이 없어요',
            body: AskCopy.noRecordBody(reply.seasonRange),
            footer: AskRatingButtons(
              question: '이 결과가 맞는 것 같나요?',
              rating: rating,
              onRate: (r) => unawaited(_notifier.rate(r)),
              onOpenRecords: _openRecords,
            ),
          ),
          const SizedBox(height: 24),
          suggestionList('다른 질문', others),
        ],
        AskLimitView(:final kind, :final secondsLeft) => [
          AskNoticeCard(
            title: AskCopy.limitTitle(kind),
            body: AskCopy.limitBody(kind),
            footer: kind.locksInput
                ? AskCardButton(label: '기록 탭에서 찾아보기', onPressed: _openRecords)
                : AskCardButton(
                    label: AskCopy.retryCountdown(secondsLeft),
                    onPressed: secondsLeft > 0
                        ? null
                        : () => unawaited(_notifier.retry()),
                  ),
          ),
        ],
        AskErrorView() => [
          AskNoticeCard(
            title: '지금은 답을 만들지 못했어요',
            body: '잠시 뒤에 다시 시도해 주세요. 기록 탭의 다른 기록은 그대로 볼 수 있어요.',
            footer: AskCardButton(
              label: '다시 시도',
              icon: Icons.refresh,
              primary: true,
              onPressed: () => unawaited(_notifier.retry()),
            ),
          ),
        ],
      },
    ];
  }
}
