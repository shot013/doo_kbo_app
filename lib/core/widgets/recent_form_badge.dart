import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/recent_form.dart';

/// 최근 경기 결과 동그라미 하나. 승은 강조색, 패·무는 회색 (KAN-152, 디자인 08).
class RecentFormBadge extends StatelessWidget {
  const RecentFormBadge({required this.result, this.size = 28, super.key});

  /// 서버 결과 코드 'W'/'L'/'D'.
  final String result;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = isWinResult(result) ? AppColors.accent : AppColors.textMuted;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        recentResultLabel(result),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
