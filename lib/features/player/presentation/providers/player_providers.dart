import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/player_position.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/result.dart';
import '../../data/datasources/player_remote_data_source.dart';
import '../../data/repositories/player_repository_impl.dart';
import '../../domain/entities/player_detail.dart';
import '../../domain/entities/player_summary.dart';
import '../../domain/repositories/player_repository.dart';
import '../../domain/usecases/get_player_detail.dart';
import '../../domain/usecases/get_players.dart';

final playerRemoteDataSourceProvider = Provider<PlayerRemoteDataSource>((ref) {
  return PlayerRemoteDataSourceImpl(ref.watch(dioProvider));
});

final playerRepositoryProvider = Provider<PlayerRepository>((ref) {
  return PlayerRepositoryImpl(
    ref.watch(playerRemoteDataSourceProvider),
    ref.watch(networkInfoProvider),
  );
});

final getPlayersProvider = Provider<GetPlayers>((ref) {
  return GetPlayers(ref.watch(playerRepositoryProvider));
});

final getPlayerDetailProvider = Provider<GetPlayerDetail>((ref) {
  return GetPlayerDetail(ref.watch(playerRepositoryProvider));
});

final playerListProvider =
    AsyncNotifierProvider<PlayerListNotifier, List<PlayerSummary>>(
      PlayerListNotifier.new,
    );

/// 검색어/포지션/팀 필터 중 하나라도 바뀌면 [build]가 다시 실행되어
/// 그때마다 서버에 새로 요청한다(클라이언트 사이드 필터링을 하지 않음).
/// 정렬(타자는 타율순, 투수는 평균자책순, 기록 없는 선수는 뒤로)도 서버가
/// 처리하므로 응답 순서를 그대로 쓴다 — 클라이언트 정렬을 추가하지 않는다.
class PlayerListNotifier extends AsyncNotifier<List<PlayerSummary>> {
  @override
  Future<List<PlayerSummary>> build() async {
    final search = ref.watch(playerSearchQueryProvider).trim();
    final position = ref.watch(playerPositionFilterProvider);
    final teamCode = ref.watch(playerTeamFilterProvider);

    final result = await ref
        .read(getPlayersProvider)
        .call(
          GetPlayersParams(
            search: search.isEmpty ? null : search,
            teamCode: teamCode,
            position: position,
          ),
        );
    return switch (result) {
      Ok<List<PlayerSummary>>(:final value) => value,
      Err<List<PlayerSummary>>(:final failure) => throw failure,
    };
  }
}

final playerSearchQueryProvider =
    NotifierProvider<PlayerSearchQueryNotifier, String>(
      PlayerSearchQueryNotifier.new,
    );

class PlayerSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;
}

final playerPositionFilterProvider =
    NotifierProvider<PlayerPositionFilterNotifier, PlayerPosition?>(
      PlayerPositionFilterNotifier.new,
    );

class PlayerPositionFilterNotifier extends Notifier<PlayerPosition?> {
  @override
  PlayerPosition? build() => null;

  void select(PlayerPosition? position) => state = position;
}

final playerTeamFilterProvider =
    NotifierProvider<PlayerTeamFilterNotifier, String?>(
      PlayerTeamFilterNotifier.new,
    );

class PlayerTeamFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? teamCode) => state = teamCode;
}

final playerDetailProvider = FutureProvider.family<PlayerDetail, String>((
  ref,
  playerId,
) async {
  final result = await ref
      .read(getPlayerDetailProvider)
      .call(GetPlayerDetailParams(playerId));
  return switch (result) {
    Ok<PlayerDetail>(:final value) => value,
    Err<PlayerDetail>(:final failure) => throw failure,
  };
});

/// 선수 상세 `상대 기록`에서 고른 칸. 0이면 구단별, 1이면 상대 선수별.
/// 선수 상세가 여러 장 쌓일 수 있어 선수마다 따로 둔다.
final playerVsTabProvider = NotifierProvider.autoDispose
    .family<PlayerVsTabNotifier, int, String>(PlayerVsTabNotifier.new);

class PlayerVsTabNotifier extends Notifier<int> {
  PlayerVsTabNotifier(this.playerId);

  final String playerId;

  @override
  int build() => 0;

  void select(int index) => state = index;
}
