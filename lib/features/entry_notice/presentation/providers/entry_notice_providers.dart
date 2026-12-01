import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/result.dart';
import '../../../usage_metrics/presentation/providers/usage_metrics_providers.dart';
import '../../../usage_metrics/presentation/usage_tracker.dart';
import '../../data/datasources/entry_notice_remote_data_source.dart';
import '../../data/repositories/entry_notice_repository_impl.dart';
import '../../domain/entities/entry_notice.dart';
import '../../domain/repositories/entry_notice_repository.dart';
import '../../domain/usecases/get_active_entry_notice.dart';
import '../entry_notice_actions.dart';

/// 공지 확인 전용 Dio. 3초 안에 답이 없으면 막지 않고 들어가야 하므로 앱 API의
/// 10초 제한과 오류 보고([dioProvider])를 쓰지 않는다. 실패는 설계상 "막지 않음"이라
/// 오류 이벤트로 남기지 않는다.
final entryNoticeDioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: EntryNoticeRemoteDataSourceImpl.defaultTimeout,
      receiveTimeout: EntryNoticeRemoteDataSourceImpl.defaultTimeout,
    ),
  );
  // 에뮬레이터 QA(NOTICE-01)가 logcat에서 이 요청을 확인한다.
  if (kDebugMode) dio.interceptors.add(debugLogInterceptor());
  return dio;
});

final entryNoticeRemoteDataSourceProvider =
    Provider<EntryNoticeRemoteDataSource>((ref) {
      return EntryNoticeRemoteDataSourceImpl(ref.watch(entryNoticeDioProvider));
    });

final entryNoticeRepositoryProvider = Provider<EntryNoticeRepository>((ref) {
  return EntryNoticeRepositoryImpl(
    ref.watch(entryNoticeRemoteDataSourceProvider),
    ref.watch(networkInfoProvider),
  );
});

final getActiveEntryNoticeProvider = Provider<GetActiveEntryNotice>((ref) {
  return GetActiveEntryNotice(ref.watch(entryNoticeRepositoryProvider));
});

final entryNoticeActionsProvider = Provider<EntryNoticeActions>((ref) {
  return const PlatformEntryNoticeActions();
});

final entryNoticeAnalyticsProvider = Provider<EntryNoticeAnalytics>((ref) {
  return UsageEntryNoticeAnalytics(ref.watch(usageTrackerProvider));
});

/// 팝업 노출·확인 지표 (관리자 웹 "앱 > 유저 액션").
abstract interface class EntryNoticeAnalytics {
  void shown(EntryNotice notice);
  void confirmed(EntryNotice notice);

  /// 앱을 끝내기 전에 쌓인 이벤트를 보낸다.
  Future<void> flush();
}

class UsageEntryNoticeAnalytics implements EntryNoticeAnalytics {
  const UsageEntryNoticeAnalytics(this._tracker);

  final UsageTracker _tracker;

  @override
  void shown(EntryNotice notice) =>
      _tracker.action('entry_notice_shown', _params(notice));

  @override
  void confirmed(EntryNotice notice) =>
      _tracker.action('entry_notice_confirm', _params(notice));

  @override
  Future<void> flush() => _tracker.flush();

  static Map<String, Object?> _params(EntryNotice notice) => {
    'noticeId': notice.id,
    'noticeType': notice.type.code,
  };
}

/// 지금 띄울 진입 차단 공지. null이면 막지 않는다.
final entryNoticeProvider = NotifierProvider<EntryNoticeNotifier, EntryNotice?>(
  EntryNoticeNotifier.new,
);

class EntryNoticeNotifier extends Notifier<EntryNotice?> {
  int _requestSeq = 0;

  @override
  EntryNotice? build() => null;

  /// 서버에 띄울 공지를 묻는다. 앱을 새로 켤 때와 백그라운드에서 돌아올 때 부른다.
  ///
  /// 실패(3초 초과, 오류, 오프라인)하면 지금 상태를 그대로 둔다. 처음 켤 때는
  /// 막지 않고 들어가고, 이미 떠 있는 팝업은 오프라인으로 바꿔도 닫히지 않는다.
  /// 자동 재시도는 하지 않는다.
  Future<void> check() async {
    final appInfo = ref.read(usageAppInfoProvider);
    // main()을 거치지 않는 위젯 테스트 등에서는 묻지 않는다.
    if (appInfo == null) return;
    final seq = ++_requestSeq;
    final result = await ref
        .read(getActiveEntryNoticeProvider)
        .call(
          EntryNoticeQuery(
            platform: appInfo.platform,
            appVersion: appInfo.appVersion,
          ),
        );
    // 더 나중에 보낸 확인이 있으면 이 결과는 버린다.
    if (!ref.mounted || seq != _requestSeq) return;
    if (result case Ok(:final value)) state = value;
  }
}
