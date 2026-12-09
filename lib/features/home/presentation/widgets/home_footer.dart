import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';

/// 홈 스크롤 맨 아래의 `개인정보처리방침 · 버전 x.y.z` 한 줄 (KAN-152 A1).
/// 방침만 눌리고 바깥 브라우저로 열린다. 버전을 읽지 못했으면 방침만 보인다.
class HomeFooter extends ConsumerWidget {
  const HomeFooter({super.key});

  static const double height = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(usageAppInfoProvider)?.visibleVersion;
    const style = TextStyle(color: AppColors.textMuted, fontSize: 12);

    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          InkWell(
            onTap: _openPrivacyPolicy,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '개인정보처리방침',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.textMuted,
                ),
              ),
            ),
          ),
          if (version != null) Text(' · 버전 $version', style: style),
        ],
      ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    try {
      await launchUrl(
        Uri.parse(AppConstants.privacyPolicyUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (error) {
      debugPrint('[home] 개인정보처리방침을 열지 못했습니다: $error');
    }
  }
}
