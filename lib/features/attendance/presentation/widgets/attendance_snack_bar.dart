import 'package:flutter/material.dart';

import '../../../../core/widgets/action_snack_bar.dart';

/// 직관 체크·해제 뒤의 스낵바. 예: `나의 직관에 추가했어요` [보기]
void showAttendanceSnackBar(
  BuildContext context, {
  required String message,
  required String actionLabel,
  required VoidCallback onAction,
}) => showActionSnackBar(
  context,
  message: message,
  actionLabel: actionLabel,
  onAction: onAction,
);

const attendanceAddedMessage = '나의 직관에 추가했어요';
const attendanceRemovedMessage = '나의 직관에서 뺐어요';
