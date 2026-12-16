import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 생성형 AI 사전 고지 (S2, AI 기본법). 질문 전부터 모든 상태에서 스크롤 맨 위에 둔다.
class AskAiNotice extends StatelessWidget {
  const AskAiNotice({super.key});

  static const title = '생성형 AI가 답해요';
  static const body = '답이 틀릴 수 있으니 근거 표를 함께 확인해 주세요. 보낸 질문은 답을 만드는 데 쓰여요.';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.auto_awesome, size: 18, color: AppColors.info),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
