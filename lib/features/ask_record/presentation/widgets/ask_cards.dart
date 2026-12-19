import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/ask_outcome.dart';
import 'ask_evidence_table.dart';

final _cardDecoration = AppCard.decoration;

/// 보낸 질문. 말풍선을 쓰지 않는다(대화가 이어진다고 읽히지 않게).
class AskQuestionHeader extends StatelessWidget {
  const AskQuestionHeader({
    required this.question,
    required this.onEdit,
    super.key,
  });

  final String question;

  /// null이면 연필을 숨긴다(기다리는 중, 잠김).
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final onEdit = this.onEdit;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '질문',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                question,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (onEdit != null) ...[
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Semantics(
              container: true,
              button: true,
              label: '질문 고쳐 쓰기',
              excludeSemantics: true,
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  onTap: onEdit,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      '질문 고쳐 쓰기',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 답을 기다리는 동안. 8초 뒤 둘째 줄을 바꾼다.
class AskWaitingCard extends StatelessWidget {
  const AskWaitingCard({required this.isLong, super.key});

  static const title = '기록을 찾고 있어요';
  static const shortWait = '보통 몇 초면 돼요';
  static const longWait = '조금 더 걸리고 있어요. 잠시만 기다려 주세요';

  final bool isLong;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              title,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isLong ? longWait : shortWait,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            const ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.9,
                    child: SkeletonBox(height: 10),
                  ),
                  SizedBox(height: 8),
                  FractionallySizedBox(
                    widthFactor: 0.6,
                    child: SkeletonBox(height: 10),
                  ),
                  SizedBox(height: 14),
                  SkeletonBox(height: 72, radius: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 답 카드 (S5): 답 문장, 근거 표, 평가. AI 고지는 같은 화면 위쪽 면의
/// [AskAiNotice]가 맡는다(KAN-179 예상도 ask-answer에 답마다 붙는 머리 없음).
class AskAnswerCard extends StatelessWidget {
  const AskAnswerCard({
    required this.answer,
    required this.rating,
    required this.onRate,
    required this.onOpenRecords,
    super.key,
  });

  static const moreRows = '표는 10줄까지만 보여요';

  final AskAnswered answer;
  final AskRating? rating;
  final ValueChanged<AskRating> onRate;
  final VoidCallback onOpenRecords;

  @override
  Widget build(BuildContext context) {
    final basis = answer.basis;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              answer.answer,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
            ),
          ),
          if (!answer.table.isEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '근거 기록',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (basis != null && basis.isNotEmpty) _BasisBadge(basis),
              ],
            ),
            const SizedBox(height: 8),
            AskEvidenceTable(table: answer.table),
            if (answer.table.hasMore) ...[
              const SizedBox(height: 10),
              const Text(
                moreRows,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ],
          const SizedBox(height: 18),
          AskRatingButtons(
            question: '이 답이 도움이 됐나요?',
            rating: rating,
            onRate: onRate,
            onOpenRecords: onOpenRecords,
          ),
        ],
      ),
    );
  }
}

class _BasisBadge extends StatelessWidget {
  const _BasisBadge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
    );
  }
}

/// 도움 됐어요·이상해요. 답 하나에 한 번이고 바꿀 수 없다. 이상해요 뒤에는
/// 기록 탭으로 가는 한 줄을 붙인다.
class AskRatingButtons extends StatelessWidget {
  const AskRatingButtons({
    required this.question,
    required this.rating,
    required this.onRate,
    required this.onOpenRecords,
    super.key,
  });

  static const thanks = '알려 주셔서 고마워요';
  static const openRecords = '기록 탭에서 직접 확인해 보세요';

  final String question;
  final AskRating? rating;
  final ValueChanged<AskRating> onRate;
  final VoidCallback onOpenRecords;

  @override
  Widget build(BuildContext context) {
    final rated = rating != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: rated,
          child: Text(
            rated ? thanks : question,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _RatingButton(
                label: '도움 됐어요',
                primary: true,
                selected: rating == AskRating.good,
                dimmed: rated && rating != AskRating.good,
                onTap: rated ? null : () => onRate(AskRating.good),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _RatingButton(
                label: '이상해요',
                primary: false,
                selected: rating == AskRating.bad,
                dimmed: rated && rating != AskRating.bad,
                onTap: rated ? null : () => onRate(AskRating.bad),
              ),
            ),
          ],
        ),
        if (rating == AskRating.bad) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: onOpenRecords,
              style: TextButton.styleFrom(
                foregroundColor: HeroColors.of(context).accent,
                minimumSize: const Size(0, 44),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    openRecords,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 평가 버튼 (높이 42, 알약). 도움 됐어요는 옅은 팀 색 바탕, 이상해요는 흰
/// 바탕에 테두리. 고른 쪽은 굵은 테두리, 고르지 않은 쪽은 흐리게.
class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.label,
    required this.primary,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final String label;
  final bool primary;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final foreground = primary ? hero.onSoft : AppColors.textPrimary;
    final radius = BorderRadius.circular(21);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: dimmed ? 0.45 : 1,
        child: Material(
          color: primary ? hero.soft : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: selected
                ? BorderSide(color: foreground, width: 1.5)
                : primary
                ? BorderSide.none
                : const BorderSide(color: AppColors.line, width: 1.5),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: SizedBox(
              height: 42,
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 범위 밖, 기록 없음, 횟수 초과, 오류 안내 카드 (아이콘 상자 없이 제목과 글,
/// KAN-179 B7·B11).
class AskNoticeCard extends StatelessWidget {
  const AskNoticeCard({
    required this.title,
    required this.body,
    this.footer,
    super.key,
  });

  final String title;
  final String body;

  /// 버튼이나 평가 줄.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final footer = this.footer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          if (footer != null) ...[const SizedBox(height: 16), footer],
        ],
      ),
    );
  }
}

/// 안내 카드의 폭 전체 버튼 (높이 48, 모서리 14). 다시 시도만 위쪽 면 색 바탕,
/// 나머지는 흰 바탕에 테두리.
class AskCardButton extends StatelessWidget {
  const AskCardButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final bool primary;

  /// null이면 꺼진 버튼(1분 제한의 남은 시간).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final enabled = onPressed != null;
    final foreground = primary
        ? hero.onHero
        : enabled
        ? AppColors.textPrimary
        : AppColors.textMuted;
    final icon = this.icon;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: Material(
        color: primary ? hero.hero : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: primary
              ? BorderSide.none
              : const BorderSide(color: AppColors.line, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Semantics(
            container: true,
            button: true,
            enabled: enabled,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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

/// 보내기를 눌렀을 때 오프라인이면 입력 줄 위에 보인다.
class AskOfflineBanner extends StatelessWidget {
  const AskOfflineBanner({super.key});

  static const message = '인터넷에 연결되어 있지 않아요. 연결한 뒤 다시 보내 주세요.';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.amberSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(Icons.wifi_off, size: 18, color: AppColors.amber),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
