import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/shared_preferences_provider.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';
import '../../data/repositories/favorite_team_repository_impl.dart';
import '../../domain/repositories/favorite_team_repository.dart';
import '../../domain/usecases/get_favorite_team.dart';
import '../../domain/usecases/my_team_prompt.dart';
import '../../domain/usecases/set_favorite_team.dart';

final favoriteTeamRepositoryProvider = Provider<FavoriteTeamRepository>((ref) {
  return FavoriteTeamRepositoryImpl(ref.watch(sharedPreferencesProvider));
});

final getFavoriteTeamProvider = Provider<GetFavoriteTeam>((ref) {
  return GetFavoriteTeam(ref.watch(favoriteTeamRepositoryProvider));
});

final setFavoriteTeamProvider = Provider<SetFavoriteTeam>((ref) {
  return SetFavoriteTeam(ref.watch(favoriteTeamRepositoryProvider));
});

final getMyTeamPromptDismissedProvider = Provider<GetMyTeamPromptDismissed>((
  ref,
) {
  return GetMyTeamPromptDismissed(ref.watch(favoriteTeamRepositoryProvider));
});

final dismissMyTeamPromptProvider = Provider<DismissMyTeamPrompt>((ref) {
  return DismissMyTeamPrompt(ref.watch(favoriteTeamRepositoryProvider));
});

final favoriteTeamCodeProvider =
    AsyncNotifierProvider<FavoriteTeamCodeNotifier, String?>(
      FavoriteTeamCodeNotifier.new,
    );

class FavoriteTeamCodeNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final result = await ref
        .read(getFavoriteTeamProvider)
        .call(const NoParams());
    return switch (result) {
      Ok<String?>(:final value) => value,
      Err<String?>(:final failure) => throw failure,
    };
  }

  Future<void> select(String? teamCode) async {
    final result = await ref
        .read(setFavoriteTeamProvider)
        .call(SetFavoriteTeamParams(teamCode));
    switch (result) {
      case Ok<void>():
        state = AsyncData(teamCode);
        ref.read(usageTrackerProvider).action(
          teamCode == null ? 'favorite_team_clear' : 'favorite_team_set',
          {'teamCode': ?teamCode},
        );
      case Err<void>(:final failure):
        state = AsyncError(failure, StackTrace.current);
    }
  }
}

/// 시즌 홈 MY팀 권유 카드를 닫았는지 (KAN-153 B8). 읽지 못하면 닫지 않은
/// 것으로 본다.
final myTeamPromptDismissedProvider =
    AsyncNotifierProvider<MyTeamPromptDismissedNotifier, bool>(
      MyTeamPromptDismissedNotifier.new,
    );

class MyTeamPromptDismissedNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final result = await ref
        .read(getMyTeamPromptDismissedProvider)
        .call(const NoParams());
    return switch (result) {
      Ok<bool>(:final value) => value,
      Err<bool>() => false,
    };
  }

  /// 저장하지 못해도 이번 실행에서는 닫는다.
  Future<void> dismiss() async {
    state = const AsyncData(true);
    await ref.read(dismissMyTeamPromptProvider).call(const NoParams());
  }
}
