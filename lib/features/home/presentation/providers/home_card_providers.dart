import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';

/// 홈 카드 누름을 사용 지표 액션으로 남긴다. 비시즌 홈(킥오프 1605672 4장)과
/// 시즌 홈(KAN-153)이 같이 쓴다.
void trackHomeCardTap(WidgetRef ref, String card) {
  ref.read(usageTrackerProvider).action('home_card_tap', {'card': card});
}

/// 시즌 홈에서 MY팀 경기 아래 다른 경기를 펼쳤는지 (KAN-153 B4). 처음에는
/// 접혀 있고 저장하지 않는다.
final otherGamesExpandedProvider =
    NotifierProvider<OtherGamesExpandedNotifier, bool>(
      OtherGamesExpandedNotifier.new,
    );

class OtherGamesExpandedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}
