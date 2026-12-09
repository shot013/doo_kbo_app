import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../favorite_team/presentation/providers/favorite_team_providers.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../../standing/presentation/providers/standing_providers.dart';
import '../../../team/presentation/providers/team_providers.dart';
import '../../domain/entities/home_mode.dart';
import '../providers/home_mode_providers.dart';
import '../widgets/home_footer.dart';
import '../widgets/my_attendance_section.dart';
import '../widgets/my_team_card.dart';
import '../widgets/recent_game_section.dart';
import '../widgets/today_game_section.dart';
import 'offseason_home.dart';

/// HOME 탭. 경기가 있는 기간에는 시즌 홈, 경기가 없는 기간에는 비시즌 홈을
/// 보인다 (킥오프 1605672 3장).
class HomeBody extends ConsumerWidget {
  const HomeBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(homeModeProvider)
        .when(
          data: (mode) => switch (mode) {
            HomeMode.season => const _SeasonHome(),
            HomeMode.offseason => const OffseasonHome(),
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.textPrimary),
          ),
          // homeModeProvider는 오류를 시즌 홈으로 바꿔 주므로 여기 오지 않는다.
          error: (error, stackTrace) => const _SeasonHome(),
        );
  }
}

class _SeasonHome extends ConsumerWidget {
  const _SeasonHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(todayGamesProvider);
        ref.invalidate(recentGameResultsProvider);
        ref.invalidate(standingListProvider);
        ref.invalidate(teamListProvider);
        if (ref.read(favoriteTeamCodeProvider).value case final teamCode?) {
          ref.invalidate(nextGameProvider(teamCode));
        }
      },
      // 세로 간격은 KAN-153 디자인 09 "시즌 홈 세로 간격"을 따른다.
      child: const SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TodayDateLabel(),
            SizedBox(height: 10),
            MyTeamSlot(),
            TodayGameSection(),
            SizedBox(height: 24),
            MyAttendanceSection(),
            SizedBox(height: 24),
            RecentGameSection(),
            SizedBox(height: 24),
            HomeFooter(),
            BottomNavSpacer(),
          ],
        ),
      ),
    );
  }
}
