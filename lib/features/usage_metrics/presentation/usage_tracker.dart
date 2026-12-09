import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/utils/result.dart';
import '../domain/entities/usage_app_info.dart';
import '../domain/entities/usage_event.dart';
import '../domain/repositories/usage_event_repository.dart';

/// 앱 시작, 화면 진입, 유저 액션, 오류를 사용 지표 이벤트로 만들어 기기 큐에 넣고
/// 주기적으로 서버에 보낸다 (정책서 6.3, KAN-44). 전송 실패는 앱 사용을 막지 않는다.
class UsageTracker {
  UsageTracker({
    required this._repository,
    required this._appInfo,
    required this._installId,
    required String Function() newId,
    required this._now,
    this.flushInterval = const Duration(seconds: 60),
  }) : _newId = newId,
       sessionId = newId();

  /// 수집하지 않는 트래커. 위젯 테스트처럼 main()을 거치지 않는 환경에서 쓴다.
  UsageTracker.disabled()
    : _repository = null,
      _appInfo = const UsageAppInfo(
        appVersion: UsageAppInfo.unknownVersion,
        platform: 'android',
        osVersion: null,
      ),
      _installId = '',
      _newId = _noId,
      _now = DateTime.now,
      sessionId = '',
      flushInterval = Duration.zero;

  static String _noId() => '';

  static const _maxMessageLength = 200;

  final UsageEventRepository? _repository;
  final UsageAppInfo _appInfo;
  final String _installId;
  final String Function() _newId;
  final DateTime Function() _now;
  final Duration flushInterval;

  /// 앱 실행마다 새로 만드는 id.
  final String sessionId;

  String? _currentRoute;
  String? _currentTab;
  Timer? _timer;
  AppLifecycleListener? _lifecycleListener;
  bool _started = false;

  bool get isEnabled => _repository != null;

  /// 지금 보고 있는 화면의 라우트 이름. action·error 이벤트의 route가 된다.
  String? get currentRoute => _currentRoute;

  /// 앱 시작 이벤트를 남기고, 바로 한 번 보낸 뒤 [flushInterval]마다와
  /// 백그라운드로 갈 때 보낸다. 앱 실행마다 한 번만 부른다.
  void start() {
    if (!isEnabled || _started) return;
    _started = true;
    _record(UsageEventType.start, 'app_start');
    unawaited(flush());
    _timer = Timer.periodic(flushInterval, (_) {
      if (_repository!.pendingCount > 0) unawaited(flush());
    });
    _lifecycleListener = AppLifecycleListener(onHide: () => unawaited(flush()));
  }

  /// 화면 진입. 같은 화면이 연달아 들어오면 한 번만 센다.
  void screen(String name) {
    if (!isEnabled || name == _currentRoute) return;
    final previous = _currentRoute;
    _currentRoute = name;
    _record(UsageEventType.screen, name, route: name, previousRoute: previous);
  }

  /// 하단 탭 전환(앱 시작 시 첫 탭 포함). 탭 위에 열린 상세 화면을 닫고
  /// 돌아올 때 [returnToTab]이 이 탭을 다시 센다.
  void tab(String name) {
    _currentTab = name;
    screen(name);
  }

  /// 상세 화면을 닫고 하단 탭 화면으로 돌아왔을 때.
  void returnToTab() {
    final tab = _currentTab;
    if (tab != null) screen(tab);
  }

  /// 버튼 등 유저 액션. [params]에 개인 정보를 넣지 않는다.
  void action(String name, [Map<String, Object?>? params]) {
    _record(UsageEventType.action, name, params: params);
  }

  /// 앱 오류. [name]은 오류 유형, [message]는 관리자 웹 오류 목록에 보이는 짧은 설명.
  void error(String name, {String? message, int? statusCode, String? path}) {
    final shortMessage = message != null && message.length > _maxMessageLength
        ? message.substring(0, _maxMessageLength)
        : message;
    _record(
      UsageEventType.error,
      name,
      params: {
        'message': ?shortMessage,
        'statusCode': ?statusCode,
        'path': ?path,
      },
    );
  }

  Future<void> flush() async {
    final repository = _repository;
    if (repository == null) return;
    try {
      final result = await repository.flush();
      // 에뮬레이터 QA(MET)에서 전송 결과를 logcat으로 확인한다.
      debugPrint(switch (result) {
        Ok(:final value) =>
          '[usage] 전송 $value건, 남음 ${repository.pendingCount}건',
        Err(:final failure) =>
          '[usage] 전송 실패(${failure.message}), 남음 ${repository.pendingCount}건',
      });
    } catch (error) {
      debugPrint('[usage] 이벤트 전송 중 오류: $error');
    }
  }

  void dispose() {
    _timer?.cancel();
    _lifecycleListener?.dispose();
  }

  void _record(
    UsageEventType type,
    String name, {
    String? route,
    String? previousRoute,
    Map<String, Object?>? params,
  }) {
    final repository = _repository;
    if (repository == null) return;
    try {
      repository.enqueue(
        UsageEvent(
          eventId: _newId(),
          eventType: type,
          name: name,
          route: route ?? _currentRoute,
          previousRoute: previousRoute,
          params: params == null || params.isEmpty ? null : params,
          installId: _installId,
          sessionId: sessionId,
          appVersion: _appInfo.appVersion,
          platform: _appInfo.platform,
          osVersion: _appInfo.osVersion,
          occurredAt: _now().toUtc(),
        ),
      );
    } catch (error) {
      debugPrint('[usage] 이벤트를 저장하지 못했습니다: $error');
    }
  }
}
