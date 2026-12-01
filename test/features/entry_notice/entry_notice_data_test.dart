import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/entry_notice/data/datasources/entry_notice_remote_data_source.dart';
import 'package:jikgwan/features/entry_notice/data/models/entry_notice_model.dart';
import 'package:jikgwan/features/entry_notice/data/repositories/entry_notice_repository_impl.dart';
import 'package:jikgwan/features/entry_notice/domain/entities/entry_notice.dart';

import '../../support/fake_http_client_adapter.dart';

class _HangingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => Completer<ResponseBody>().future;

  @override
  void close({bool force = false}) {}
}

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo(this._connected);

  final bool _connected;

  @override
  Future<bool> get isConnected async => _connected;
}

class _FakeRemote implements EntryNoticeRemoteDataSource {
  _FakeRemote({this.notice, this.error});

  final EntryNoticeModel? notice;
  final Exception? error;
  int calls = 0;

  @override
  Future<EntryNoticeModel?> getActiveNotice({
    required String platform,
    required String appVersion,
  }) async {
    calls++;
    final error = this.error;
    if (error != null) throw error;
    return notice;
  }
}

Dio _dio(HttpClientAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

void main() {
  group('EntryNoticeModel.fromJson', () {
    test('parses the v1 notice object', () {
      final model = EntryNoticeModel.fromJson({
        'id': 3,
        'type': 'maintenance',
        'title': '서버 점검 안내',
        'message': '줄바꿈\n가능',
        'startsAt': '2026-12-02T15:00:00.000Z',
        'endsAt': null,
      });
      expect(model.id, 3);
      expect(model.type, EntryNoticeType.maintenance);
      expect(model.message, '줄바꿈\n가능');
      expect(model.startsAt, DateTime.utc(2026, 12, 2, 15));
      expect(model.endsAt, isNull);
    });
  });

  group('EntryNoticeRemoteDataSourceImpl', () {
    test(
      'sends platform and app version and returns null without notice',
      () async {
        final adapter = FakeHttpClientAdapter.success({'notice': null});
        final source = EntryNoticeRemoteDataSourceImpl(_dio(adapter));

        final notice = await source.getActiveNotice(
          platform: 'android',
          appVersion: '2.1.0',
        );

        expect(notice, isNull);
        expect(adapter.lastRequest!.path, '/app-notices/active');
        expect(adapter.lastRequest!.queryParameters, {
          'platform': 'android',
          'appVersion': '2.1.0',
        });
      },
    );

    test('returns the notice', () async {
      final adapter = FakeHttpClientAdapter.success({
        'notice': {
          'id': 7,
          'type': 'force_update',
          'title': '업데이트가 필요해요',
          'message': '새 버전에서만 앱을 이용할 수 있어요.',
          'startsAt': null,
          'endsAt': null,
        },
      });
      final source = EntryNoticeRemoteDataSourceImpl(_dio(adapter));

      final notice = await source.getActiveNotice(
        platform: 'android',
        appVersion: '2.0.9',
      );

      expect(notice!.id, 7);
      expect(notice.type, EntryNoticeType.forceUpdate);
    });

    test('throws ServerException on HTTP errors', () async {
      final adapter = FakeHttpClientAdapter.response(
        '<html>502</html>',
        statusCode: 502,
      );
      final source = EntryNoticeRemoteDataSourceImpl(_dio(adapter));

      expect(
        source.getActiveNotice(platform: 'android', appVersion: '2.1.0'),
        throwsA(isA<ServerException>()),
      );
    });

    test('throws ServerException on a malformed body', () async {
      final adapter = FakeHttpClientAdapter.success({'notice': 'oops'});
      final source = EntryNoticeRemoteDataSourceImpl(_dio(adapter));

      expect(
        source.getActiveNotice(platform: 'android', appVersion: '2.1.0'),
        throwsA(isA<ServerException>()),
      );
    });

    test('gives up after the timeout', () async {
      final source = EntryNoticeRemoteDataSourceImpl(
        _dio(_HangingAdapter()),
        timeout: const Duration(milliseconds: 50),
      );

      expect(
        source.getActiveNotice(platform: 'android', appVersion: '2.1.0'),
        throwsA(isA<ServerException>()),
      );
    });

    test('uses a 3 second limit by default', () {
      expect(
        EntryNoticeRemoteDataSourceImpl.defaultTimeout,
        const Duration(seconds: 3),
      );
    });
  });

  group('EntryNoticeRepositoryImpl', () {
    test('returns NetworkFailure offline without calling the server', () async {
      final remote = _FakeRemote();
      final repository = EntryNoticeRepositoryImpl(
        remote,
        const _FakeNetworkInfo(false),
      );

      final result = await repository.getActiveNotice(
        platform: 'android',
        appVersion: '2.1.0',
      );

      expect((result as Err).failure, isA<NetworkFailure>());
      expect(remote.calls, 0);
    });

    test('maps ServerException to ServerFailure', () async {
      final repository = EntryNoticeRepositoryImpl(
        _FakeRemote(error: const ServerException()),
        const _FakeNetworkInfo(true),
      );

      final result = await repository.getActiveNotice(
        platform: 'android',
        appVersion: '2.1.0',
      );

      expect((result as Err).failure, isA<ServerFailure>());
    });

    test('returns the notice', () async {
      const notice = EntryNoticeModel(
        id: 1,
        type: EntryNoticeType.etc,
        title: '서비스 이용 안내',
        message: '잠시 뒤 다시 이용해 주세요.',
      );
      final repository = EntryNoticeRepositoryImpl(
        _FakeRemote(notice: notice),
        const _FakeNetworkInfo(true),
      );

      final result = await repository.getActiveNotice(
        platform: 'android',
        appVersion: '2.1.0',
      );

      expect((result as Ok<EntryNotice?>).value, notice);
    });
  });
}
