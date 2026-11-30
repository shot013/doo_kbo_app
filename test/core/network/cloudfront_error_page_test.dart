import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/data/repositories/standing_repository_impl.dart';

import '../../support/fake_http_client_adapter.dart';

class _Online implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

/// 서버 배포(재시작) 중 CloudFront는 JSON이 아닌 HTML 502/504 페이지를 준다.
/// 앱은 이것을 다른 5xx와 같은 서버 오류로 보여야 한다 (KAN-44).
void main() {
  const html =
      '<!DOCTYPE HTML><HTML><HEAD><TITLE>ERROR: The request could not be '
      'satisfied</TITLE></HEAD><BODY><H1>502 ERROR</H1></BODY></HTML>';

  for (final status in [502, 504]) {
    test('CloudFront HTML $status page becomes ServerFailure', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://test'))
        ..httpClientAdapter = FakeHttpClientAdapter.response(
          html,
          statusCode: status,
        );
      final repository = StandingRepositoryImpl(
        StandingRemoteDataSourceImpl(dio),
        _Online(),
      );

      final result = await repository.getStandings();

      final failure = (result as Err).failure;
      expect(failure, isA<ServerFailure>());
      expect(failure.message, '서버 오류가 발생했습니다.');
    });
  }
}
