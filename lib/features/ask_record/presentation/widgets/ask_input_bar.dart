import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../domain/entities/ask_copy.dart';

/// 화면 맨 아래 입력 줄 (S4). 키보드가 올라오면 그 위에 붙는다.
class AskInputBar extends StatelessWidget {
  const AskInputBar({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.canSubmit,
    required this.hintText,
    required this.onSend,
    super.key,
  });

  static const defaultHint = '궁금한 기록을 물어보세요';
  static const waitingHint = '답을 기다리고 있어요';
  static const lockedHint = '내일 다시 물어볼 수 있어요';
  static const privacyLine = '내 연락처, 주소 같은 개인정보는 적지 말아 주세요';

  final TextEditingController controller;
  final FocusNode focusNode;

  /// 기다리는 중이거나 잠겼으면 false: 입력 칸을 50% 흐리게, 누르지 않게.
  final bool enabled;

  /// 1분 제한을 세는 동안 false: 글은 쓸 수 있지만 보내기 버튼은 꺼 둔다.
  final bool canSubmit;
  final String hintText;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.surface),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final length = value.text.characters.length;
              final canSend =
                  enabled && canSubmit && value.text.trim().isNotEmpty;
              final atLimit = length >= AskCopy.questionMaxLength;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Opacity(
                          opacity: enabled ? 1 : 0.5,
                          child: _Field(
                            controller: controller,
                            focusNode: focusNode,
                            enabled: enabled,
                            hintText: hintText,
                            onSubmitted: canSend ? onSend : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _SendButton(
                        enabled: canSend,
                        onPressed: () => onSend(controller.text),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 6, right: 58),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            privacyLine,
                            maxLines: 2,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AskCopy.counter(length),
                          semanticsLabel:
                              '${AskCopy.questionMaxLength}자 중 $length자',
                          style: TextStyle(
                            color: atLimit
                                ? AppColors.amber
                                : AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: atLimit
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.hintText,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final String hintText;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      minLines: 1,
      maxLines: 4,
      textInputAction: TextInputAction.send,
      onSubmitted: onSubmitted,
      // 붙여 넣은 글도 100자에서 자른다 (예상도 04 ③).
      inputFormatters: [
        LengthLimitingTextInputFormatter(AskCopy.questionMaxLength),
      ],
      cursorColor: HeroColors.of(context).accent,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.track,
        hintText: hintText,
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 15),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        disabledBorder: border(Colors.transparent),
        focusedBorder: border(HeroColors.of(context).accent),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: '질문 보내기',
      excludeSemantics: true,
      child: Material(
        color: enabled ? hero.hero : AppColors.track,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              Icons.arrow_upward_rounded,
              size: 22,
              color: enabled ? hero.onHero : AppColors.textFaint,
            ),
          ),
        ),
      ),
    );
  }
}
