import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/hero_colors.dart';
import '../utils/recent_form.dart';

/// 최근 경기 결과 칸 하나 (모서리 8 사각). 승은 강조색 바탕, 패는 테두리만,
/// 무는 회색 바탕. [onHero]면 위쪽 면 위 모양(승은 위쪽 면 글자색 바탕에 위쪽 면
/// 색 글자, 패는 위쪽 면 글자색 테두리) (KAN-179 리뷰 반영 규칙).
class RecentFormBadge extends StatelessWidget {
  const RecentFormBadge({
    required this.result,
    this.size = 28,
    this.onHero = false,
    super.key,
  });

  /// 서버 결과 코드 'W'/'L'/'D'.
  final String result;
  final double size;
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final win = isWinResult(result);
    final loss = isLossResult(result);
    Color? background;
    Color foreground;
    Border? border;
    if (win) {
      background = onHero ? hero.onHero : hero.accent;
      foreground = onHero ? hero.hero : Colors.white;
    } else if (loss) {
      final edge = onHero ? hero.onHero : AppColors.textFaint;
      border = Border.all(color: edge, width: 1.5);
      foreground = onHero ? hero.onHero : AppColors.textMuted;
    } else {
      background = onHero ? hero.glass : AppColors.graySoft;
      foreground = onHero ? hero.onHero : AppColors.gray;
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: border,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(
        recentResultLabel(result),
        style: TextStyle(
          color: foreground,
          fontSize: size * 0.46,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
