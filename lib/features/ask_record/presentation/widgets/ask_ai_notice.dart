import 'package:flutter/material.dart';

/// 생성형 AI 사전 고지 (S2, AI 기본법). 기록 질문 위쪽 면에 지금 문구 그대로
/// 둔다(KAN-179 A6). 위쪽 면 글자색을 물려받는다.
class AskAiNotice extends StatelessWidget {
  const AskAiNotice({super.key});

  static const title = '생성형 AI가 답해요';
  static const body = '답이 틀릴 수 있으니 근거 표를 함께 확인해 주세요. 보낸 질문은 답을 만드는 데 쓰여요.';

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$title. ',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          TextSpan(text: body),
        ],
      ),
      style: TextStyle(fontSize: 12.5, height: 1.5),
    );
  }
}
