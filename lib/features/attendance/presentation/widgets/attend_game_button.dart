import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_source.dart';
import '../providers/attendance_providers.dart';
import 'attendance_toggle.dart';

/// 경기 요약 점수 카드 아래 버튼. `이 경기 직관했어요` ⇄ `직관한 경기예요`
/// (정책서 5.8, 5.9).
class AttendGameButton extends ConsumerWidget {
  const AttendGameButton({required this.game, super.key});

  final GameResult game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attended = ref.watch(
      attendanceRecordsProvider.select((list) => list.contains(game.gameId)),
    );

    Future<void> onPressed() => toggleAttendance(
      context,
      ref,
      game: AttendanceGame.fromGameResult(game),
      source: AttendanceSource.gameSummary,
    );

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          attended ? Icons.check_circle : Icons.add,
          size: 18,
          color: attended ? AppColors.accent : AppColors.textPrimary,
        ),
        label: Text(
          attended ? '직관한 경기예요' : '이 경기 직관했어요',
          style: TextStyle(
            color: attended ? AppColors.accent : AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: attended ? AppColors.accentSoft : null,
          side: BorderSide(
            color: attended ? AppColors.accent : AppColors.border,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
