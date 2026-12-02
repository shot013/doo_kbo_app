import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_label.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../game/presentation/providers/game_providers.dart';
import '../../domain/entities/home_mode.dart';

/// 시즌 홈과 비시즌 홈 중 무엇을 보일지. 오늘의 경기와 최근 경기 결과(지금 쓰는
/// API)로 정한다. 둘 중 하나라도 불러오지 못하면 지금까지처럼 시즌 홈을 보인다.
final homeModeProvider = Provider<AsyncValue<HomeMode>>((ref) {
  final today = ref.watch(todayGamesProvider);
  final recent = ref.watch(recentGameResultsProvider);
  if (today.hasError || recent.hasError) {
    return const AsyncData(HomeMode.season);
  }
  final todayGames = today.value;
  final results = recent.value;
  if (todayGames == null || results == null) return const AsyncLoading();
  return AsyncData(
    homeModeOf(
      hasTodayGames: todayGames.isNotEmpty,
      latestFinishedGameDate: results.firstOrNull?.gameDate,
      today: isoDate(ref.watch(clockProvider)()),
    ),
  );
});

/// 비시즌 홈이 돌아보는 끝난 시즌 (예: 2026).
final endedSeasonYearProvider = Provider<int>((ref) {
  return endedSeasonYear(
    latestFinishedGameDate: ref
        .watch(recentGameResultsProvider)
        .value
        ?.firstOrNull
        ?.gameDate,
    today: ref.watch(clockProvider)(),
  );
});
