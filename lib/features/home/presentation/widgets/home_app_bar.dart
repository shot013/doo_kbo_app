import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../favorite_team/presentation/widgets/favorite_team_picker_sheet.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 20,
      title: const _Wordmark(),
      actions: const [_FavoriteTeamBadge(), SizedBox(width: 16)],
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

/// 현재 즐겨찾기 중인 팀을 앱바 우측에 로고로 보여준다. 탭하면 즐겨찾기
/// 팀 설정 시트가 열려, 어느 탭에서든 바로 바꿀 수 있다. 즐겨찾기 팀이
/// 없으면 아무것도 표시하지 않는다.
class _FavoriteTeamBadge extends ConsumerWidget {
  const _FavoriteTeamBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteTeamCode = ref.watch(favoriteTeamCodeProvider).value;
    if (favoriteTeamCode == null) {
      return const SizedBox.shrink();
    }

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => showFavoriteTeamPicker(context),
      child: Container(
        height: 36,
        padding: const EdgeInsets.fromLTRB(8, 0, 10, 0),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TeamLogo(teamCode: favoriteTeamCode, size: 24),
            const SizedBox(width: 6),
            Text(
              kboTeamVisibleName(favoriteTeamCode),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
