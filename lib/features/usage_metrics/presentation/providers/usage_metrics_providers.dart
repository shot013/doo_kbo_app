import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/shared_preferences_provider.dart';
import '../../../../core/utils/uuid.dart';
import '../../data/datasources/usage_event_local_data_source.dart';
import '../../data/datasources/usage_event_remote_data_source.dart';
import '../../data/repositories/usage_event_repository_impl.dart';
import '../../domain/entities/usage_app_info.dart';
import '../../domain/entities/usage_environment.dart';
import '../../domain/repositories/usage_event_repository.dart';
import '../usage_tracker.dart';

/// main()에서 [loadUsageAppInfo]로 읽은 값으로 override한다. override하지 않으면
/// (위젯 테스트 등) 사용 지표를 수집하지 않는다.
final usageAppInfoProvider = Provider<UsageAppInfo?>((ref) => null);

/// main()에서 [loadUsageEnvironment]로 읽은 값으로 override한다. 테스트 환경
/// (디버그 빌드, 에뮬레이터, Test Lab)이면 사용 지표를 수집하지 않는다 (KAN-146).
final usageEnvironmentProvider = Provider<UsageEnvironment?>((ref) => null);

/// 지표 전송 전용 Dio. 앱 API용 [dioProvider]의 오류 보고를 거치지 않게 따로 둔다
/// (전송 실패가 다시 오류 이벤트가 되지 않도록).
final usageDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
    ),
  );
});

final usageEventLocalDataSourceProvider = Provider<UsageEventLocalDataSource>((
  ref,
) {
  return UsageEventLocalDataSourceImpl(ref.watch(sharedPreferencesProvider));
});

final usageEventRepositoryProvider = Provider<UsageEventRepository>((ref) {
  return UsageEventRepositoryImpl(
    local: ref.watch(usageEventLocalDataSourceProvider),
    remote: UsageEventRemoteDataSourceImpl(ref.watch(usageDioProvider)),
    networkInfo: ref.watch(networkInfoProvider),
    now: DateTime.now,
  );
});

final usageTrackerProvider = Provider<UsageTracker>((ref) {
  final appInfo = ref.watch(usageAppInfoProvider);
  if (appInfo == null) return UsageTracker.disabled();
  final environment = ref.watch(usageEnvironmentProvider);
  if (environment != null && !environment.collectsUsage) {
    // 에뮬레이터 QA에서 logcat으로 확인한다.
    debugPrint('[usage] 테스트 환경이라 사용 지표를 보내지 않습니다: $environment');
    return UsageTracker.disabled();
  }
  final tracker = UsageTracker(
    repository: ref.watch(usageEventRepositoryProvider),
    appInfo: appInfo,
    installId: ref
        .watch(usageEventLocalDataSourceProvider)
        .installId(generateUuidV4),
    newId: generateUuidV4,
    now: DateTime.now,
  );
  ref.onDispose(tracker.dispose);
  return tracker;
});
