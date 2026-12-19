import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// 공통 카드: 흰 바탕, 모서리 20, 옅은 그림자, 테두리 없음 (KAN-179 10-tokens).
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  static const List<BoxShadow> shadow = [
    BoxShadow(color: AppColors.shadow, blurRadius: 20, offset: Offset(0, 6)),
  ];

  static final BoxDecoration decoration = BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(AppRadius.card),
    boxShadow: shadow,
  );

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    return Container(
      width: double.infinity,
      decoration: decoration,
      child: onTap == null
          ? body
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: onTap,
                child: body,
              ),
            ),
    );
  }
}
