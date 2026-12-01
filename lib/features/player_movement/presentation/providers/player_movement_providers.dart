import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../../data/datasources/player_movement_remote_data_source.dart';
import '../../data/repositories/player_movement_repository_impl.dart';
import '../../domain/entities/player_movements.dart';
import '../../domain/repositories/player_movement_repository.dart';
import '../../domain/usecases/get_player_movements.dart';

final playerMovementRemoteDataSourceProvider =
    Provider<PlayerMovementRemoteDataSource>((ref) {
      return PlayerMovementRemoteDataSourceImpl(ref.watch(dioProvider));
    });

final playerMovementRepositoryProvider = Provider<PlayerMovementRepository>((
  ref,
) {
  return PlayerMovementRepositoryImpl(
    ref.watch(playerMovementRemoteDataSourceProvider),
    ref.watch(networkInfoProvider),
  );
});

final getPlayerMovementsProvider = Provider<GetPlayerMovements>((ref) {
  return GetPlayerMovements(ref.watch(playerMovementRepositoryProvider));
});

/// 지금 대비 중인 시즌의 선수 이동 (홈 카드와 전력 보강 현황 화면이 같이 본다).
final playerMovementsProvider = FutureProvider<PlayerMovements>((ref) async {
  final result = await ref
      .read(getPlayerMovementsProvider)
      .call(const NoParams());
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
});

/// 화면에서 고른 구단. null이면 전체. 처음 값은 라우트의 `team`.
final selectedMovementTeamProvider = NotifierProvider.autoDispose
    .family<SelectedMovementTeamNotifier, String?, String?>(
      SelectedMovementTeamNotifier.new,
    );

class SelectedMovementTeamNotifier extends Notifier<String?> {
  SelectedMovementTeamNotifier(this._initial);

  final String? _initial;

  @override
  String? build() => _initial;

  void select(String? teamCode) => state = teamCode;
}
