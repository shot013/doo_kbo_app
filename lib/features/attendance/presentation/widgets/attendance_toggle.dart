import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_source.dart';
import '../providers/attendance_providers.dart';
import '../screens/my_attendance_screen.dart';
import 'attendance_snack_bar.dart';

/// 직관 체크와 해제를 바꾸고 스낵바를 띄운다. 체크하면 [보기]로 나의 직관,
/// 빼면 [되돌리기]. 경기 요약 버튼과 홈 직관 버튼이 같이 쓴다 (정책서 5.9).
Future<void> toggleAttendance(
  BuildContext context,
  WidgetRef ref, {
  required AttendanceGame game,
  required AttendanceSource source,
}) async {
  final notifier = ref.read(attendanceRecordsProvider.notifier);
  Future<void> check() => notifier.check(game, source);

  if (notifier.isAttended(game.gameId)) {
    await notifier.uncheck(game.gameId, source);
    if (!context.mounted) return;
    showAttendanceSnackBar(
      context,
      message: attendanceRemovedMessage,
      actionLabel: '되돌리기',
      onAction: check,
    );
  } else {
    await check();
    if (!context.mounted) return;
    showAttendanceSnackBar(
      context,
      message: attendanceAddedMessage,
      actionLabel: '보기',
      onAction: () => context.goNamed(MyAttendanceScreen.routeName),
    );
  }
}
