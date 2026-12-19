import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../game/domain/entities/game_result.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_source.dart';
import '../providers/attendance_providers.dart';
import 'attendance_toggle.dart';

/// 경기 요약 위쪽 면 바로 아래 버튼. `이 경기 직관했어요` ⇄ `직관한 경기예요`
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

    final hero = HeroColors.of(context);
    final label = attended ? '직관한 경기예요' : '이 경기 직관했어요';
    final icon = Icon(attended ? Icons.check_rounded : Icons.add_rounded);
    return SizedBox(
      width: double.infinity,
      height: 48,
      // 체크 전은 강조색 테두리, 체크 뒤는 옅은 강조색 바탕 (KAN-179 B3).
      child: attended
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: icon,
              label: Text(label),
              style: FilledButton.styleFrom(
                backgroundColor: hero.soft,
                foregroundColor: hero.onSoft,
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: icon,
              label: Text(label),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surface,
              ),
            ),
    );
  }
}
