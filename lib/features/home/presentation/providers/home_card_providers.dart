import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';

/// 홈 카드 누름을 사용 지표 액션으로 남긴다. 비시즌 홈(킥오프 1605672 4장)과
/// 시즌 홈(KAN-153)이 같이 쓴다.
void trackHomeCardTap(WidgetRef ref, String card) {
  ref.read(usageTrackerProvider).action('home_card_tap', {'card': card});
}
