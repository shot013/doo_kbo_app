import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 실제 HTTP 요청 없이 Dio가 정해진 응답/에러를 받도록 하는 테스트용 어댑터.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter.success(Object responseBody)
    : _responseBody = responseBody is String
          ? responseBody
          : jsonEncode(responseBody),
      _statusCode = 200,
      _contentType = Headers.jsonContentType,
      _error = null;

  /// 상태 코드와 Content-Type을 지정한 응답. 예: CloudFront의 HTML 502 페이지.
  FakeHttpClientAdapter.response(
    String responseBody, {
    required this._statusCode,
    this._contentType = 'text/html',
  }) : _responseBody = responseBody,
       _error = null;

  FakeHttpClientAdapter.failure(DioException error)
    : _responseBody = null,
      _statusCode = 0,
      _contentType = Headers.jsonContentType,
      _error = error;

  final String? _responseBody;
  final int _statusCode;
  final String _contentType;
  final DioException? _error;

  /// 마지막으로 받은 요청. 보낸 경로·본문을 확인할 때 쓴다.
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    final error = _error;
    if (error != null) throw error;
    return ResponseBody.fromString(
      _responseBody!,
      _statusCode,
      headers: {
        Headers.contentTypeHeader: [_contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
