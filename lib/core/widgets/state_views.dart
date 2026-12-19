import 'package:flutter/material.dart';

import '../error/failures.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/hero_colors.dart';
import '../utils/korean_particle.dart';
import 'app_card.dart';

/// 불러오지 못했을 때의 카드: 제목, 한 줄 설명, "다시 시도" 버튼(C1).
/// 인터넷이 끊긴 오류([NetworkFailure])면 "인터넷 연결이 끊겼어요"를 보인다
/// (예상도 full/09 "오류", "연결 끊김").
class ErrorRetryCard extends StatelessWidget {
  const ErrorRetryCard({
    required this.error,
    required this.what,
    required this.onRetry,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  /// 실패 원인. [NetworkFailure]면 연결 끊김 문구.
  final Object error;

  /// 무엇을 불러오지 못했는지 ("순위", "경기 정보"). "~를 불러오지 못했어요"에 들어간다.
  final String what;
  final VoidCallback onRetry;
  final EdgeInsetsGeometry margin;

  static const offlineTitle = '인터넷 연결이 끊겼어요';
  static const offlineBody = '연결된 뒤 다시 시도해 주세요';
  static const errorBody = '잠시 뒤 다시 시도해 주세요';
  static const retryLabel = '다시 시도';

  static String errorTitle(String what) => '${withEulReul(what)} 불러오지 못했어요';

  @override
  Widget build(BuildContext context) {
    final offline = error is NetworkFailure;
    return Padding(
      padding: margin,
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
        child: Column(
          children: [
            Text(
              offline ? offlineTitle : errorTitle(what),
              textAlign: TextAlign.center,
              style: AppText.cardTitle.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              offline ? offlineBody : errorBody,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            SoftButton(
              label: retryLabel,
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// 옅은 강조색 바탕의 폭 전체 버튼 (높이 48, 모서리 16). "다시 시도" 같은
/// 두 번째 행동.
class SoftButton extends StatelessWidget {
  const SoftButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: hero.soft,
          foregroundColor: hero.onSoft,
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 6),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// 빈 상태·안내 카드: 가운데 굵은 한 줄과 보조 한 줄 (예상도 full/09 "검색 결과 없음").
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    required this.title,
    this.body,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  final String title;
  final String? body;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final text = body;
    return Padding(
      padding: margin,
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.list.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (text != null) ...[
              const SizedBox(height: 4),
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 불러오는 중 자리 표시 상자.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    this.width,
    required this.height,
    this.radius = 8,
    this.color = AppColors.skeleton,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// 목록 하나를 불러오는 중: 회색 줄이 든 카드 (예상도 full/09 "불러오는 중").
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    this.lines = 3,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  final int lines;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: AppCard(
        child: Semantics(
          label: '불러오는 중',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < lines; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                SkeletonBox(
                  width: i == 0 ? 120 : null,
                  height: i == 0 ? 14 : 36,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
