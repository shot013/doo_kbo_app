import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 직관 체크·해제 뒤의 스낵바. 예: `나의 직관에 추가했어요` [보기]
void showAttendanceSnackBar(
  BuildContext context, {
  required String message,
  required String actionLabel,
  required VoidCallback onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: AppColors.surfaceHigh,
        behavior: SnackBarBehavior.floating,
        // action이 있는 SnackBar는 Flutter 기본값이 persist(자동으로 닫히지 않음)라
        // 화면을 옮겨도 남아 HOME 카드를 가렸다. 기본 시간(4초) 뒤 닫히게 한다.
        persist: false,
        content: Text(
          message,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
        ),
        action: SnackBarAction(
          label: actionLabel,
          textColor: AppColors.accent,
          onPressed: onAction,
        ),
      ),
    );
}

const attendanceAddedMessage = '나의 직관에 추가했어요';
const attendanceRemovedMessage = '나의 직관에서 뺐어요';
