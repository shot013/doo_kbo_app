import 'dart:async';

import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../models/entry_notice_model.dart';

abstract interface class EntryNoticeRemoteDataSource {
  /// 지금 띄울 공지. 없으면 null. 실패하면 [ServerException].
  Future<EntryNoticeModel?> getActiveNotice({
    required String platform,
    required String appVersion,
  });
}

class EntryNoticeRemoteDataSourceImpl implements EntryNoticeRemoteDataSource {
  const EntryNoticeRemoteDataSourceImpl(
    this._dio, {
    this.timeout = defaultTimeout,
  });

  /// 이 시간 안에 답이 없으면 막지 않고 들어간다 (킥오프 3장 5번).
  static const defaultTimeout = Duration(seconds: 3);

  final Dio _dio;
  final Duration timeout;

  @override
  Future<EntryNoticeModel?> getActiveNotice({
    required String platform,
    required String appVersion,
  }) async {
    try {
      final response = await _dio
          .get<Map<String, dynamic>>(
            '/app-notices/active',
            queryParameters: {'platform': platform, 'appVersion': appVersion},
          )
          .timeout(timeout);
      final notice = response.data?['notice'];
      if (notice == null) return null;
      return EntryNoticeModel.fromJson(notice as Map<String, dynamic>);
    } on DioException {
      throw const ServerException();
    } on TimeoutException {
      throw const ServerException('공지 확인 시간이 지났습니다.');
    } on TypeError {
      throw const ServerException('공지 응답 형식이 올바르지 않습니다.');
    }
  }
}
