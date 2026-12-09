import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 지금 시각. 테스트에서 고정하려고 provider로 둔다.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
