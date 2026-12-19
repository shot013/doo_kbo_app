import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/hero_colors.dart';

class _NavTab {
  const _NavTab(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// 다섯 탭, 이름은 늘 보인다(A7 "홈").
const _tabs = [
  _NavTab(Icons.home_outlined, Icons.home_rounded, '홈'),
  _NavTab(Icons.stadium_outlined, Icons.stadium, '나의 직관'),
  _NavTab(
    Icons.format_list_numbered_rounded,
    Icons.format_list_numbered_rounded,
    '순위',
  ),
  _NavTab(Icons.bar_chart_rounded, Icons.bar_chart_rounded, '기록'),
  _NavTab(Icons.person_outline_rounded, Icons.person_rounded, '선수'),
];

/// 화면 아래에 붙은 흰 탭 바. 지금 탭은 옅은 강조색 알약(56×32) 위 아이콘과
/// 굵은 이름 (예상도 10-tokens "아래 탭").
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const double barHeight = 80;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    // 탭 칸 크기가 고정이라 큰 글씨 설정에서도 이름이 넘치지 않게 1.2배까지만 키운다.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: AppColors.navShadow,
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: barHeight,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _NavItem(
                      tab: _tabs[i],
                      hero: hero,
                      active: navigationShell.currentIndex == i,
                      onTap: () => navigationShell.goBranch(
                        i,
                        initialLocation: i == navigationShell.currentIndex,
                      ),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.hero,
    required this.active,
    required this.onTap,
  });

  final _NavTab tab;
  final HeroColors hero;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 56,
              height: 32,
              decoration: BoxDecoration(
                color: active ? hero.soft : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                active ? tab.activeIcon : tab.icon,
                size: 24,
                color: active ? hero.onSoft : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
