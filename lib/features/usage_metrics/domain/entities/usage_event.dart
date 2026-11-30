import 'package:equatable/equatable.dart';

/// 앱이 자체 서버로 보내는 사용 지표 이벤트 종류 (정책서 6.3 "사용 지표 수집 형식").
enum UsageEventType {
  start('start'),
  screen('screen'),
  action('action'),
  error('error');

  const UsageEventType(this.value);

  final String value;

  static UsageEventType? fromValue(String? value) {
    for (final type in values) {
      if (type.value == value) return type;
    }
    return null;
  }
}

/// 사용 지표 이벤트 하나. 서버 명세는 KAN-43 댓글 "앱 지표 API 명세 v1".
class UsageEvent extends Equatable {
  const UsageEvent({
    required this.eventId,
    required this.eventType,
    required this.name,
    required this.route,
    required this.previousRoute,
    required this.params,
    required this.installId,
    required this.sessionId,
    required this.appVersion,
    required this.platform,
    required this.osVersion,
    required this.occurredAt,
  });

  /// 재전송 때 서버가 중복을 거르는 UUID v4.
  final String eventId;
  final UsageEventType eventType;

  /// screen은 라우트 이름, action은 이벤트 이름, error는 오류 유형.
  final String name;
  final String? route;
  final String? previousRoute;

  /// 작은 JSON 객체. 개인 정보는 넣지 않는다.
  final Map<String, Object?>? params;
  final String installId;
  final String sessionId;
  final String appVersion;

  /// `android` 또는 `ios`.
  final String platform;
  final String? osVersion;

  /// UTC.
  final DateTime occurredAt;

  @override
  List<Object?> get props => [
    eventId,
    eventType,
    name,
    route,
    previousRoute,
    params,
    installId,
    sessionId,
    appVersion,
    platform,
    osVersion,
    occurredAt,
  ];
}
