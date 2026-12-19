import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/hero_colors.dart';

/// 배지 색의 뜻 (10-tokens "뜻이 있는 색").
enum BadgeTone {
  /// 남음(잔류·재계약).
  green,

  /// 나감(이적).
  amber,

  /// 들어옴(영입·트레이드).
  blue,

  /// 그 밖(은퇴·방출·입대), 전체 보기의 종류.
  gray,

  /// FA 자격 등 강조.
  accent,
}

/// 높이 24, 모서리 8, 옅은 바탕에 진한 글자 12/700.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.label, required this.tone, super.key});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final (background, foreground) = switch (tone) {
      BadgeTone.green => (AppColors.greenSoft, AppColors.green),
      BadgeTone.amber => (AppColors.amberSoft, AppColors.amber),
      BadgeTone.blue => (AppColors.blueSoft, AppColors.blue),
      BadgeTone.gray => (AppColors.graySoft, AppColors.gray),
      BadgeTone.accent => (hero.soft, hero.onSoft),
    };
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
