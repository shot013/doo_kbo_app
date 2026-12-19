import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 되돌리기·보기 같은 버튼 하나가 붙은 스낵바. 예: `나의 직관에 추가했어요` [보기]
void showActionSnackBar(
  BuildContext context, {
  required String message,
  required String actionLabel,
  required VoidCallback onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: AppColors.inverse,
        behavior: SnackBarBehavior.floating,
        // action이 있는 SnackBar는 Flutter 기본값이 persist(자동으로 닫히지 않음)라
        // 화면을 옮겨도 남아 HOME 카드를 가렸다. 기본 시간(4초) 뒤 닫히게 한다.
        persist: false,
        content: Text(
          message,
          style: const TextStyle(color: AppColors.onInverse, fontSize: 14),
        ),
        action: SnackBarAction(
          label: actionLabel,
          textColor: AppColors.inverseAccent,
          onPressed: onAction,
        ),
      ),
    );
}
