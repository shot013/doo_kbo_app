import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../domain/entities/entry_notice.dart';

/// 진입 차단 팝업 카드 (KAN-179 B7, 예상도 dialog-maint·dialog-update).
/// 아이콘 상자 없이 제목·글·버튼. 닫는 동작은 없고 버튼은 하나다.
class EntryNoticeDialog extends StatelessWidget {
  const EntryNoticeDialog({
    super.key,
    required this.notice,
    required this.onConfirm,
  });

  final EntryNotice notice;

  /// 처리 중이면 null로 넘겨 버튼을 막는다.
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final period = notice.maintenancePeriodLabel;

    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.hero - 4),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              notice.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              notice.message,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            if (period != null) ...[
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: '점검 시간',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    const TextSpan(text: '  '),
                    TextSpan(
                      text: period,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: hero.hero,
                  foregroundColor: hero.onHero,
                  disabledBackgroundColor: hero.hero,
                  disabledForegroundColor: hero.onHero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(notice.confirmLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
