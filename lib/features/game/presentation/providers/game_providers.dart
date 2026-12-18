import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/network/retry_policy.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/utils/date_label.dart';
import '../../../../core/utils/result.dart';
import '../../data/datasources/game_remote_data_source.dart';
import '../../data/repositories/game_repository_impl.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_preview.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/entities/game_stat.dart';
import '../../domain/entities/season_opener.dart';
import '../../domain/repositories/game_repository.dart';
import '../../domain/usecases/get_game_preview.dart';
import '../../domain/usecases/get_game_stats.dart';
import '../../domain/usecases/get_games.dart';
import '../../domain/usecases/get_next_game.dart';
import '../../domain/usecases/get_recent_game_results.dart';
import '../../domain/usecases/get_season_opener.dart';
import '../../domain/usecases/get_team_opening_games.dart';

final gameRemoteDataSourceProvider = Provider<GameRemoteDataSource>((ref) {
  return GameRemoteDataSourceImpl(ref.watch(dioProvider));
});

final gameRepositoryProvider = Provider<GameRepository>((ref) {
  return GameRepositoryImpl(
    ref.watch(gameRemoteDataSourceProvider),
    ref.watch(networkInfoProvider),
  );
});

final getGamesProvider = Provider<GetGames>((ref) {
  return GetGames(ref.watch(gameRepositoryProvider));
});

final getGameStatsProvider = Provider<GetGameStats>((ref) {
  return GetGameStats(ref.watch(gameRepositoryProvider));
});

final getRecentGameResultsProvider = Provider<GetRecentGameResults>((ref) {
  return GetRecentGameResults(ref.watch(gameRepositoryProvider));
});

final getGamePreviewProvider = Provider<GetGamePreview>((ref) {
  return GetGamePreview(ref.watch(gameRepositoryProvider));
});

final gamePreviewProvider = FutureProvider.family<GamePreview, String>((
  ref,
  gameId,
) async {
  final result = await ref
      .read(getGamePreviewProvider)
      .call(GetGamePreviewParams(gameId));
  return switch (result) {
    Ok<GamePreview>(:final value) => value,
    Err<GamePreview>(:final failure) => throw failure,
  };
});

final gameListProvider = AsyncNotifierProvider<GameListNotifier, List<Game>>(
  GameListNotifier.new,
);

class GameListNotifier extends AsyncNotifier<List<Game>> {
  @override
  Future<List<Game>> build() async {
    final result = await ref
        .read(getGamesProvider)
        .call(const GetGamesParams());
    return switch (result) {
      Ok<List<Game>>(:final value) => value,
      Err<List<Game>>(:final failure) => throw failure,
    };
  }
}

final gameStatsProvider = FutureProvider.family<List<GameStat>, String>((
  ref,
  gameId,
) async {
  final result = await ref
      .read(getGameStatsProvider)
      .call(GetGameStatsParams(gameId: gameId));
  return switch (result) {
    Ok<List<GameStat>>(:final value) => value,
    Err<List<GameStat>>(:final failure) => throw failure,
  };
});

final todayGamesProvider =
    AsyncNotifierProvider<TodayGamesNotifier, List<Game>>(
      TodayGamesNotifier.new,
    );

class TodayGamesNotifier extends AsyncNotifier<List<Game>> {
  @override
  Future<List<Game>> build() async {
    final today = isoDate(ref.read(clockProvider)());
    final result = await ref
        .read(getGamesProvider)
        .call(GetGamesParams(gameDate: today));
    return switch (result) {
      Ok<List<Game>>(:final value) => value,
      Err<List<Game>>(:final failure) => throw failure,
    };
  }
}

final getNextGameProvider = Provider<GetNextGame>((ref) {
  return GetNextGame(ref.watch(gameRepositoryProvider));
});

/// 팀 코드의 오늘 뒤 첫 경기 (KAN-153 B3). 일정이 없으면 null. 홈의 한 줄이라
/// 서버 오류만 짧게 다시 하고, 그래도 안 되면 일정이 없을 때처럼 보인다.
final nextGameProvider = FutureProvider.family<Game?, String>((
  ref,
  teamCode,
) async {
  final today = isoDate(ref.read(clockProvider)());
  final result = await ref
      .read(getNextGameProvider)
      .call(GetNextGameParams(teamCode: teamCode, today: today));
  return switch (result) {
    Ok<Game?>(:final value) => value,
    Err<Game?>(:final failure) => throw failure,
  };
}, retry: retryServerErrorsOnly);

final recentGameResultsProvider =
    AsyncNotifierProvider<RecentGameResultsNotifier, List<GameResult>>(
      RecentGameResultsNotifier.new,
    );

/// 서버가 날짜 미지정 시 가장 최근에 종료 경기가 있는 날짜를 골라주므로
/// 클라이언트에서는 별도 날짜 계산 없이 그대로 요청한다.
class RecentGameResultsNotifier extends AsyncNotifier<List<GameResult>> {
  @override
  Future<List<GameResult>> build() async {
    final result = await ref
        .read(getRecentGameResultsProvider)
        .call(const GetRecentGameResultsParams());
    return switch (result) {
      Ok<List<GameResult>>(:final value) => value,
      Err<List<GameResult>>(:final failure) => throw failure,
    };
  }
}

final getSeasonOpenerProvider = Provider<GetSeasonOpener>((ref) {
  return GetSeasonOpener(ref.watch(gameRepositoryProvider));
});

/// 다음 시즌 개막일과 그날 경기. 일정이 없으면 null.
final seasonOpenerProvider = FutureProvider.autoDispose
    .family<SeasonOpener?, int>((ref, seasonYear) async {
      final result = await ref.read(getSeasonOpenerProvider).call(seasonYear);
      return switch (result) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };
    });

final getTeamOpeningGamesProvider = Provider<GetTeamOpeningGames>((ref) {
  return GetTeamOpeningGames(ref.watch(gameRepositoryProvider));
});

/// MY팀의 다음 시즌 정규시즌 첫 5경기 (KAN-174 MY팀 개막 일정 카드). 홈의
/// 카드라 서버 오류만 짧게 다시 하고, 그래도 안 되면 개막전 카드로 대신한다.
final teamOpeningGamesProvider = FutureProvider.autoDispose
    .family<List<Game>, ({String teamCode, int seasonYear})>(
      retry: retryServerErrorsOnly,
      (ref, key) async {
        final result = await ref
            .read(getTeamOpeningGamesProvider)
            .call(
              GetTeamOpeningGamesParams(
                teamCode: key.teamCode,
                seasonYear: key.seasonYear,
              ),
            );
        return switch (result) {
          Ok(:final value) => value,
          Err(:final failure) => throw failure,
        };
      },
    );
