import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../ask_record/presentation/screens/ask_record_screen.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';

/// 다섯 탭이 함께 쓰는 앱바: 왼쪽 로고, 오른쪽 "AI 질문" 버튼과 MY팀 배지
/// (KAN-171, 예상도 figma-sample/ask-appbar-workflow/design/ 01~05).
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  static const height = 48.0;

  /// 앱바 한 줄(로고, 버튼, 배지)의 글자는 기기 설정이 커도 이 배율에서 멈춘다.
  static const maxTextScale = 1.3;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 16, 0),
          child: Row(
            children: [
              _Wordmark(),
              SizedBox(width: 8),
              Expanded(child: _AppBarActions()),
            ],
          ),
        ),
      ),
    );
  }
}

/// 앱 로고: 굵은 "직관" + 금색 점.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          '직관',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            height: 1.0,
          ),
        ),
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(left: 2, bottom: 2),
          decoration: const BoxDecoration(
            color: AppColors.brand,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

/// 오른쪽 끝부터 MY팀 배지, 사이 8, AI 질문 버튼. 자리가 모자라면 배지의 팀
/// 이름부터 숨긴다(버튼 글자는 끝까지 남긴다, 예상도 03 ③).
class _AppBarActions extends ConsumerWidget {
  const _AppBarActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    final textScaler = MediaQuery.textScalerOf(context);
    final baseStyle = DefaultTextStyle.of(context).style;

    return LayoutBuilder(
      builder: (context, constraints) {
        final teamName = favoriteTeamCode == null
            ? null
            : kboTeamVisibleName(favoriteTeamCode);
        final showTeamName =
            teamName != null &&
            appBarActionsWidth(
                  teamName: teamName,
                  textScaler: textScaler,
                  baseStyle: baseStyle,
                ) <=
                constraints.maxWidth;

        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const AskRecordAppBarButton(),
            if (favoriteTeamCode != null) ...[
              const SizedBox(width: _badgeGap),
              _FavoriteTeamBadge(
                teamCode: favoriteTeamCode,
                teamName: showTeamName ? teamName : null,
              ),
            ],
          ],
        );
      },
    );
  }
}

const _pillHeight = 36.0;
const _pillRadius = 18.0;
const _pillBorder = 1.0;
const _badgeGap = 8.0;
const _askPadding = EdgeInsets.fromLTRB(10, 0, 12, 0);
const _askIconSize = 16.0;
const _askIconGap = 5.0;
const _badgeLogoSize = 24.0;
const _badgeNameGap = 6.0;
const _badgeStart = 8.0;
const _badgeEndWithName = 10.0;
const _badgeEndLogoOnly = 8.0;
const _askLabel = 'AI 질문';
const _askTextStyle = TextStyle(
  color: AppColors.accent,
  fontSize: 13,
  fontWeight: FontWeight.w700,
);
const _badgeTextStyle = TextStyle(
  color: AppColors.textPrimary,
  fontSize: 15,
  fontWeight: FontWeight.w600,
);

/// 버튼과 팀 이름이 있는 배지를 함께 놓을 때 필요한 넓이(테두리 1씩 포함).
/// 이 값이 남은 넓이보다 크면 배지의 팀 이름을 숨긴다. [baseStyle]은 글꼴을
/// 맞추려고 앱바의 기본 글자 모양을 넘긴다.
double appBarActionsWidth({
  required String teamName,
  required TextScaler textScaler,
  TextStyle baseStyle = const TextStyle(),
}) {
  double textWidth(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: baseStyle.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  final button =
      _pillBorder * 2 +
      _askPadding.horizontal +
      _askIconSize +
      _askIconGap +
      textWidth(_askLabel, _askTextStyle);
  final badge =
      _pillBorder * 2 +
      _badgeStart +
      _badgeLogoSize +
      _badgeNameGap +
      textWidth(teamName, _badgeTextStyle) +
      _badgeEndWithName;
  return button + _badgeGap + badge;
}

/// 보이는 모양은 높이 36 알약이지만 위아래로 앱바 높이 48 전체가 눌린다.
/// 물결은 알약 안에서만 퍼진다.
class _AppBarPill extends StatelessWidget {
  const _AppBarPill({
    required this.onTap,
    required this.decoration,
    required this.padding,
    required this.child,
  });

  final VoidCallback onTap;
  final BoxDecoration decoration;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: HomeAppBar.height,
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(_pillRadius),
              onTap: onTap,
              child: Ink(
                height: _pillHeight,
                padding: padding,
                decoration: decoration,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 어느 탭에서든 기록 질문 화면을 하단 탭 없이 연다. 빠르게 두 번 눌러도
/// 한 번만 열린다.
///
/// 잠금을 push Future에 묶지 않는다. 기록 질문 화면에서 "기록 탭에서 찾아보기"로
/// `go`하면 그 Future가 끝나지 않아(go_router 17) 셸과 함께 살아 있는 이 버튼이
/// 영영 잠기기 때문이다. 대신 마지막으로 연 시각에서 [_reopenGuard] 동안만 막는다.
class AskRecordAppBarButton extends ConsumerStatefulWidget {
  const AskRecordAppBarButton({super.key});

  static const label = _askLabel;
  static const semanticsLabel = 'AI 질문, 기록 질문 열기';

  @override
  ConsumerState<AskRecordAppBarButton> createState() =>
      _AskRecordAppBarButtonState();
}

class _AskRecordAppBarButtonState extends ConsumerState<AskRecordAppBarButton> {
  static const _reopenGuard = Duration(milliseconds: 800);

  DateTime? _openedAt;

  void _open() {
    final now = ref.read(clockProvider)();
    final openedAt = _openedAt;
    if (openedAt != null && now.difference(openedAt) < _reopenGuard) return;
    _openedAt = now;
    unawaited(context.pushNamed<void>(AskRecordScreen.routeName));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: AskRecordAppBarButton.semanticsLabel,
      excludeSemantics: true,
      // 자식의 탭 동작이 의미 노드에서 빠지므로 여기서 다시 준다. 없으면
      // 접근성 서비스에 눌리는 항목으로 잡히지 않는다(QA 2026-12-18).
      onTap: _open,
      child: _AppBarPill(
        onTap: _open,
        padding: _askPadding,
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(_pillRadius),
          border: Border.all(color: AppColors.accent, width: _pillBorder),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome,
              size: _askIconSize,
              color: AppColors.accent,
            ),
            SizedBox(width: _askIconGap),
            Text(_askLabel, maxLines: 1, style: _askTextStyle),
          ],
        ),
      ),
    );
  }
}

/// 현재 MY팀을 로고와 팀 이름으로 보여준다. 탭하면 MY팀 시트가 열려 어느
/// 탭에서든 바로 바꿀 수 있다. [teamName]이 null이면 로고만 보인다.
class _FavoriteTeamBadge extends StatelessWidget {
  const _FavoriteTeamBadge({required this.teamCode, required this.teamName});

  final String teamCode;
  final String? teamName;

  @override
  Widget build(BuildContext context) {
    final name = teamName;
    return _AppBarPill(
      onTap: () => showFavoriteTeamPicker(context),
      padding: EdgeInsets.fromLTRB(
        _badgeStart,
        0,
        name == null ? _badgeEndLogoOnly : _badgeEndWithName,
        0,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_pillRadius),
        border: Border.all(color: AppColors.line, width: _pillBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamLogo(teamCode: teamCode, size: _badgeLogoSize),
          if (name != null) ...[
            const SizedBox(width: _badgeNameGap),
            Text(name, maxLines: 1, style: _badgeTextStyle),
          ],
        ],
      ),
    );
  }
}
