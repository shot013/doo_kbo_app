import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/hero_colors.dart';

/// 칩 (높이 34, 모서리 12). 고른 칩은 옅은 강조색 바탕에 굵은 강조 글자,
/// 아닌 칩은 흰 바탕에 구분선 테두리. [onHero]면 위쪽 면 위 모양(고른 칩은 흰
/// 바탕, 아닌 칩은 반투명).
class ToggleChip extends StatelessWidget {
  const ToggleChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.leading,
    this.onHero = false,
    super.key,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final Widget? leading;
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final Color background;
    final Color foreground;
    if (onHero) {
      background = active ? Colors.white : hero.glass;
      foreground = active ? hero.accent : hero.onHero;
    } else {
      background = active ? hero.soft : AppColors.surface;
      foreground = active ? hero.onSoft : AppColors.textMuted;
    }
    final radius = BorderRadius.circular(AppRadius.chip);
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: active || onHero
              ? BorderSide.none
              : const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 6)],
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 묶음 버튼 (높이 44, 회색 바탕 안 흰 칸). 경기 요약의 "득점 장면·투수 교체·대타",
/// 선수 상세의 상대 기록 두 표처럼 같은 자리에서 내용을 바꿔 볼 때 쓴다.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    required this.labels,
    required this.selected,
    required this.onSelect,
    this.onHero = false,
    super.key,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  /// 위쪽 면 위 모양(기록 탭 타자·투수): 반투명 바탕, 고른 칸은 흰 바탕에 진한
  /// 글자, 아닌 칸은 위쪽 면 글자색. 글자는 15.
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: onHero ? hero.glass : AppColors.track,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    alignment: Alignment.center,
                    decoration: i == selected
                        ? BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: onHero
                                ? null
                                : const [
                                    BoxShadow(
                                      color: AppColors.segmentShadow,
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                          )
                        : null,
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: onHero ? 15 : 14,
                        fontWeight: i == selected
                            ? (onHero ? FontWeight.w800 : FontWeight.w700)
                            : FontWeight.w500,
                        color: i == selected
                            ? AppColors.textPrimary
                            : (onHero ? hero.onHero : AppColors.textMuted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
