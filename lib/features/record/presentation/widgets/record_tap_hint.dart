import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

const recordTapHintMessage = '선수를 누르면 상대 팀별·상대 선수별 기록을 볼 수 있어요';

/// 기록 표 위 안내 문구 (KAN-130, 예상도 06-spec). 손가락 아이콘은 읽지 않는다.
class RecordTapHint extends StatelessWidget {
  const RecordTapHint({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.touch_app, size: 16, color: AppColors.textMuted),
        ),
        SizedBox(width: 5),
        Expanded(
          child: Text(
            recordTapHintMessage,
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
