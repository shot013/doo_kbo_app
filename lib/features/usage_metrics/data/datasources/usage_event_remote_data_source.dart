import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../models/usage_event_model.dart';

abstract interface class UsageEventRemoteDataSource {
  /// 이벤트 묶음을 보낸다 (`POST /app-events`, KAN-43 명세 v1).
  /// 다시 보내면 될 실패(네트워크, 5xx, 429)는 [ServerException],
  /// 다시 보내도 같은 실패(그 밖의 4xx)는 [InvalidRequestException]을 던진다.
  Future<void> send(List<UsageEventModel> events);
}

class UsageEventRemoteDataSourceImpl implements UsageEventRemoteDataSource {
  const UsageEventRemoteDataSourceImpl(this._dio);

  static const path = '/app-events';

  final Dio _dio;

  @override
  Future<void> send(List<UsageEventModel> events) async {
    try {
      await _dio.post<void>(
        path,
        data: {
          'events': [for (final event in events) event.toJson()],
        },
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status >= 400 && status < 500 && status != 429) {
        throw const InvalidRequestException();
      }
      throw const ServerException();
    }
  }
}
