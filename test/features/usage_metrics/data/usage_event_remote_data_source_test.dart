import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/features/usage_metrics/data/datasources/usage_event_remote_data_source.dart';
import 'package:jikgwan/features/usage_metrics/data/models/usage_event_model.dart';

import '../../../support/fake_http_client_adapter.dart';
import 'usage_event_test_helpers.dart';

void main() {
  final events = [UsageEventModel.fromEntity(usageEvent('a'))];

  UsageEventRemoteDataSourceImpl build(FakeHttpClientAdapter adapter) =>
      UsageEventRemoteDataSourceImpl(
        Dio(BaseOptions(baseUrl: 'https://test'))..httpClientAdapter = adapter,
      );

  test('posts events in the KAN-43 v1 shape', () async {
    final adapter = FakeHttpClientAdapter.response(
      '{"accepted":1,"duplicated":0,"rejected":0,"errors":[]}',
      statusCode: 202,
      contentType: Headers.jsonContentType,
    );

    await build(adapter).send(events);

    final request = adapter.lastRequest!;
    expect(request.method, 'POST');
    expect(request.path, '/app-events');
    final body = request.data as Map<String, dynamic>;
    final event = (body['events'] as List<dynamic>).single as Map;
    expect(event, {
      'eventId': 'a',
      'eventType': 'screen',
      'name': 'home',
      'route': 'home',
      'previousRoute': null,
      'params': null,
      'installId': '11111111-1111-4111-8111-111111111111',
      'sessionId': '22222222-2222-4222-8222-222222222222',
      'appVersion': '2.0.1',
      'platform': 'android',
      'osVersion': '14',
      'occurredAt': '2026-11-30T08:00:00.000Z',
    });
  });

  for (final status in [400, 413]) {
    test('$status is an invalid request that should not be retried', () {
      expect(
        build(
          FakeHttpClientAdapter.response('{}', statusCode: status),
        ).send(events),
        throwsA(isA<InvalidRequestException>()),
      );
    });
  }

  for (final status in [429, 500, 502, 504]) {
    test('$status is a server error that should be retried', () {
      expect(
        build(
          FakeHttpClientAdapter.response('<html></html>', statusCode: status),
        ).send(events),
        throwsA(isA<ServerException>()),
      );
    });
  }

  test('model round-trips through JSON', () {
    final model = events.single;
    expect(UsageEventModel.tryFromJson(model.toJson()), model);
    expect(UsageEventModel.tryFromJson({'eventType': 'unknown'}), isNull);
  });
}
