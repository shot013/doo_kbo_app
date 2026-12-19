import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';

/// 경기 요약 묶음 버튼 아래 카드. 공통 카드에 좌우 16 바깥 여백을 둔다.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AppCard(padding: padding, child: child),
    );
  }
}

/// 득점 장면·대타 기용 줄 왼쪽의 이닝 칸: 윗줄 이닝 숫자, 아랫줄 초·말
/// (KAN-179 예상도 full/04).
class InningCell extends StatelessWidget {
  const InningCell({required this.number, required this.half, super.key});

  final String number;
  final String half;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            number,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          if (half.isNotEmpty)
            Text(
              half,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

/// 이닝 칸 · 팀 로고 · 두 줄 글 · 오른쪽 글로 된 목록 줄 (득점 장면, 대타 기용).
class SummaryListRow extends StatelessWidget {
  const SummaryListRow({
    required this.inning,
    required this.logo,
    required this.title,
    required this.subtitle,
    this.trailing,
    super.key,
  });

  final Widget inning;
  final Widget logo;
  final String title;

  /// 아랫줄. [Text.rich]로 앞에 강조 글자를 붙일 수 있다.
  final InlineSpan subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    // 글자 크게에서는 오른쪽 글을 아랫줄로 내려 설명 칸이 좁아지지 않게 한다.
    final large = isLargeText(context);
    final trailing = this.trailing;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          inning,
          const SizedBox(width: 12),
          logo,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text.rich(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                if (large && trailing != null) trailing,
              ],
            ),
          ),
          if (!large && trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }
}

/// 문자중계 수집 전(`GameSummary.isDetailPending`)과 기록이 없을 때 묶음 버튼
/// 아래 두는 카드.
class SummaryMessageCard extends StatelessWidget {
  const SummaryMessageCard(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return SummaryCard(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      ),
    );
  }
}

/// 문자중계 수집 전 문구 (정책서 5.8).
const detailPendingMessage = '세부 기록을 아직 수집하고 있습니다.';
