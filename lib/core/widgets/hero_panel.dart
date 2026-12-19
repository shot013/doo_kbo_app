import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/hero_colors.dart';

/// 앱바 아래로 이어지는 위쪽 면(MY팀 색, 아래 모서리 32). 안의 글자와 아이콘은
/// 위쪽 면 글자색(흰색 또는 진한 글자)을 기본으로 물려받는다.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 22),
    this.rounded = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// false면 아래 모서리를 둥글게 하지 않는다([HeroOverlap]이 이어 그릴 때).
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: hero.hero,
        borderRadius: rounded
            ? const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.hero),
              )
            : null,
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: hero.onHero),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: hero.onHero),
          child: child,
        ),
      ),
    );
  }
}

/// 위쪽 면 아래쪽에 카드를 겹쳐 놓는다(홈의 오늘 MY팀 경기 카드). 위쪽 면은
/// [overlap]만큼 카드 뒤로 더 내려와 둥글게 끝난다.
class HeroOverlap extends StatelessWidget {
  const HeroOverlap({
    required this.hero,
    required this.card,
    this.heroPadding = const EdgeInsets.fromLTRB(20, 4, 20, 16),
    this.overlap = 40,
    this.cardPadding = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  final Widget hero;
  final Widget card;
  final EdgeInsetsGeometry heroPadding;
  final double overlap;
  final EdgeInsetsGeometry cardPadding;

  @override
  Widget build(BuildContext context) {
    final color = HeroColors.of(context).hero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroPanel(padding: heroPadding, rounded: false, child: hero),
        Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: overlap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(AppRadius.hero),
                  ),
                ),
              ),
            ),
            Padding(padding: cardPadding, child: card),
          ],
        ),
      ],
    );
  }
}

/// 묶음 제목 줄: 왼쪽 18/700 제목, 오른쪽 보조 글자나 강조색 글자 버튼.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.count,
    this.trailing,
    this.trailingIcon,
    this.onTrailingTap,
    this.emphasize = false,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 10),
    super.key,
  });

  final String title;

  /// 제목 옆 흐린 숫자. 예: `직관한 경기 8`의 `8`.
  final String? count;

  /// 오른쪽 글자 앞 아이콘 (누르는 버튼일 때만). 예: `+ 경기 추가`.
  final IconData? trailingIcon;

  /// 오른쪽 글자. [onTrailingTap]이 있으면 강조색 버튼, 없으면 보조 글자.
  final String? trailing;
  final VoidCallback? onTrailingTap;

  /// 누르는 동작이 없어도 오른쪽 글자를 강조색으로 (예: `경기 4`).
  final bool emphasize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final trailingText = trailing;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: title),
                    if (count case final count?)
                      TextSpan(
                        text: ' $count',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
                style: AppText.sectionTitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          if (trailingText != null)
            onTrailingTap == null
                ? Text(
                    trailingText,
                    style: emphasize
                        ? TextStyle(
                            color: hero.accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          )
                        : AppText.caption.copyWith(color: AppColors.textMuted),
                  )
                : InkWell(
                    onTap: onTrailingTap,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (trailingIcon case final icon?) ...[
                            Icon(icon, size: 18, color: hero.accent),
                            const SizedBox(width: 2),
                          ],
                          Text(
                            trailingText,
                            style: TextStyle(
                              color: hero.accent,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
        ],
      ),
    );
  }
}
