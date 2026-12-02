import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';

class _NavTab {
  const _NavTab(this.icon, this.label);

  final IconData icon;
  final String label;
}

const _tabs = [
  _NavTab(Icons.home, 'HOME'),
  _NavTab(Icons.stadium, '나의 직관'),
  _NavTab(Icons.emoji_events, '순위'),
  _NavTab(Icons.bar_chart, '기록'),
  _NavTab(Icons.person, '선수'),
];

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    // 탭 칸 크기가 고정이라 큰 글씨 설정에서도 이름이 넘치지 않게 1.2배까지만 키운다.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: _bar(),
    );
  }

  Widget _bar() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _tabs.length; i++) ...[
            if (i != 0) const SizedBox(width: 2),
            _NavItem(
              icon: _tabs[i].icon,
              label: _tabs[i].label,
              active: navigationShell.currentIndex == i,
              onTap: () => navigationShell.goBranch(
                i,
                initialLocation: i == navigationShell.currentIndex,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.onNavActive : AppColors.textMuted;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 62,
          height: 52,
          decoration: BoxDecoration(
            color: active ? AppColors.navActive : null,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
