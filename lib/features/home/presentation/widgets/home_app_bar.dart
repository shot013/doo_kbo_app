import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../ask_record/presentation/screens/ask_record_screen.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';

/// 다섯 탭이 함께 쓰는 앱바: 위쪽 면(MY팀 색) 위 왼쪽 로고, 오른쪽 "AI 질문"
/// 글자 버튼(A6, 반짝이 아이콘 없음)과 MY팀 칩(로고 + 펼침 표시). MY팀이 없으면
/// "MY팀 고르기" (KAN-179, 예상도 full/01·09).
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  static const height = 56.0;

  /// 앱바 한 줄(로고, 버튼, 칩)의 글자는 기기 설정이 커도 이 배율에서 멈춘다.
  static const maxTextScale = 1.3;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: AppBar(
        backgroundColor: hero.hero,
        toolbarHeight: height,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 12, 0),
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

/// 앱 로고: 기울인 굵은 "직관" + 점. 점은 흰 글자 면에서만 금색.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    return Text.rich(
      TextSpan(
        text: '직관',
        children: [
          TextSpan(
            text: '.',
            style: TextStyle(
              color: hero.isLightOnHero ? AppColors.brand : hero.onHero,
            ),
          ),
        ],
      ),
      style: TextStyle(
        color: hero.onHero,
        fontSize: 22,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: -0.5,
        height: 1.0,
      ),
    );
  }
}

/// 오른쪽 끝부터 MY팀 칩, 사이 8, AI 질문 버튼.
class _AppBarActions extends ConsumerWidget {
  const _AppBarActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Flexible(child: AskRecordAppBarButton()),
        const SizedBox(width: _badgeGap),
        if (favoriteTeamCode != null)
          _FavoriteTeamBadge(teamCode: favoriteTeamCode)
        else
          const _PickTeamButton(),
      ],
    );
  }
}

const _pillHeight = 36.0;
const _pillRadius = 18.0;
const _badgeGap = 8.0;
const _askPadding = EdgeInsets.symmetric(horizontal: 14);
const _badgeLogoSize = 28.0;
const _askLabel = 'AI 질문';
const _pickLabel = 'MY팀 고르기';
const _pillTextStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

/// 보이는 모양은 높이 36 알약이지만 위아래로 앱바 높이(56) 전체가 눌린다.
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
          widthFactor: 1,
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
        decoration: _glass(context),
        child: Center(
          widthFactor: 1,
          child: Text(
            _askLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _pillTextStyle.copyWith(
              color: HeroColors.of(context).onHero,
            ),
          ),
        ),
      ),
    );
  }
}

BoxDecoration _glass(BuildContext context) => BoxDecoration(
  color: HeroColors.of(context).glass,
  borderRadius: BorderRadius.circular(_pillRadius),
);

/// 현재 MY팀 로고와 펼침 표시. 누르면 MY팀 시트가 열려 어느 탭에서든 바꾼다.
class _FavoriteTeamBadge extends StatelessWidget {
  const _FavoriteTeamBadge({required this.teamCode});

  final String teamCode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'MY팀 ${kboTeamVisibleName(teamCode)}, 바꾸기',
      excludeSemantics: true,
      onTap: () => showFavoriteTeamPicker(context),
      child: _AppBarPill(
        onTap: () => showFavoriteTeamPicker(context),
        padding: const EdgeInsets.fromLTRB(4, 0, 6, 0),
        decoration: _glass(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TeamLogo(teamCode: teamCode, size: _badgeLogoSize),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: HeroColors.of(context).onHero,
            ),
          ],
        ),
      ),
    );
  }
}

/// MY팀이 없을 때 "MY팀 고르기". 누르면 MY팀 시트가 열린다.
class _PickTeamButton extends StatelessWidget {
  const _PickTeamButton();

  static const label = _pickLabel;

  @override
  Widget build(BuildContext context) {
    return _AppBarPill(
      onTap: () => showFavoriteTeamPicker(context),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: _glass(context),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          style: _pillTextStyle.copyWith(color: HeroColors.of(context).onHero),
        ),
      ),
    );
  }
}
