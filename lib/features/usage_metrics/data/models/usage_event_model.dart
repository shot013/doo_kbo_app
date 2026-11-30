import '../../domain/entities/usage_event.dart';

class UsageEventModel extends UsageEvent {
  const UsageEventModel({
    required super.eventId,
    required super.eventType,
    required super.name,
    required super.route,
    required super.previousRoute,
    required super.params,
    required super.installId,
    required super.sessionId,
    required super.appVersion,
    required super.platform,
    required super.osVersion,
    required super.occurredAt,
  });

  factory UsageEventModel.fromEntity(UsageEvent event) {
    if (event is UsageEventModel) return event;
    return UsageEventModel(
      eventId: event.eventId,
      eventType: event.eventType,
      name: event.name,
      route: event.route,
      previousRoute: event.previousRoute,
      params: event.params,
      installId: event.installId,
      sessionId: event.sessionId,
      appVersion: event.appVersion,
      platform: event.platform,
      osVersion: event.osVersion,
      occurredAt: event.occurredAt,
    );
  }

  /// 기기 큐에서 읽은 값. 알 수 없는 종류나 빠진 필드가 있으면 null(버린다).
  static UsageEventModel? tryFromJson(Map<String, dynamic> json) {
    final eventType = UsageEventType.fromValue(json['eventType'] as String?);
    final occurredAt = DateTime.tryParse(json['occurredAt'] as String? ?? '');
    final eventId = json['eventId'] as String?;
    final name = json['name'] as String?;
    final installId = json['installId'] as String?;
    final sessionId = json['sessionId'] as String?;
    final appVersion = json['appVersion'] as String?;
    final platform = json['platform'] as String?;
    if (eventType == null ||
        occurredAt == null ||
        eventId == null ||
        name == null ||
        installId == null ||
        sessionId == null ||
        appVersion == null ||
        platform == null) {
      return null;
    }
    final params = json['params'];
    return UsageEventModel(
      eventId: eventId,
      eventType: eventType,
      name: name,
      route: json['route'] as String?,
      previousRoute: json['previousRoute'] as String?,
      params: params is Map<String, dynamic> ? params : null,
      installId: installId,
      sessionId: sessionId,
      appVersion: appVersion,
      platform: platform,
      osVersion: json['osVersion'] as String?,
      occurredAt: occurredAt.toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
    'eventId': eventId,
    'eventType': eventType.value,
    'name': name,
    'route': route,
    'previousRoute': previousRoute,
    'params': params,
    'installId': installId,
    'sessionId': sessionId,
    'appVersion': appVersion,
    'platform': platform,
    'osVersion': osVersion,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
  };
}
