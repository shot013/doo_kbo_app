import 'package:jikgwan/features/usage_metrics/domain/entities/usage_event.dart';

UsageEvent usageEvent(String id, {DateTime? occurredAt}) => UsageEvent(
  eventId: id,
  eventType: UsageEventType.screen,
  name: 'home',
  route: 'home',
  previousRoute: null,
  params: null,
  installId: '11111111-1111-4111-8111-111111111111',
  sessionId: '22222222-2222-4222-8222-222222222222',
  appVersion: '2.0.1',
  platform: 'android',
  osVersion: '14',
  occurredAt: occurredAt ?? DateTime.utc(2026, 11, 30, 8),
);
