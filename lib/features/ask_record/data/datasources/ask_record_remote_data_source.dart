import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/ask_outcome.dart';
import '../models/ask_record_models.dart';

/// 429 횟수 초과. 저장소가 `Ok(AskLimited)`로 바꾼다.
final class AskLimitedException implements Exception {
  const AskLimitedException(this.kind, this.retryAfterSeconds);

  final AskLimitKind kind;
  final int retryAfterSeconds;
}

abstract interface class AskRecordRemoteDataSource {
  Future<AskReply> ask({required String installId, required String question});

  Future<AskSuggestions> getSuggestions();

  Future<void> rate({
    required String answerId,
    required String installId,
    required AskRating rating,
  });
}

/// 기록 질문 API (KAN-164).
class AskRecordRemoteDataSourceImpl implements AskRecordRemoteDataSource {
  const AskRecordRemoteDataSourceImpl(this._dio);

  /// 서버는 로컬 모델에 최대 15초, DB에 2초를 쓴다. 앱 기본 10초로는 모자라
  /// 이 요청만 넉넉히 기다리고, 넘으면 오류 카드로 간다 (예상도 04 ④).
  static const answerTimeout = Duration(seconds: 30);

  /// 1분 제한 응답에 시간이 없을 때 기다리는 시간.
  static const _defaultRetryAfterSeconds = 60;

  final Dio _dio;

  @override
  Future<AskReply> ask({
    required String installId,
    required String question,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/ask-record',
        data: {'installId': installId, 'question': question},
        options: Options(
          receiveTimeout: answerTimeout,
          // 429는 정해진 결과라 앱 오류 지표로 보내지 않는다.
          validateStatus: (status) =>
              status != null && (status == 429 || status ~/ 100 == 2),
        ),
      );
      final data = response.data;
      if (response.statusCode == 429) {
        final body = data is Map<String, dynamic>
            ? data
            : const <String, dynamic>{};
        final kind = askLimitKindFromJson(body['limit']);
        if (kind == null) throw const ServerException();
        final seconds = body['retryAfterSeconds'];
        throw AskLimitedException(
          kind,
          seconds is num && seconds > 0
              ? seconds.ceil()
              : _defaultRetryAfterSeconds,
        );
      }
      if (data is! Map<String, dynamic>) throw const ServerException();
      return AskReplyModel.fromJson(data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status ~/ 100 == 4) {
        throw const InvalidRequestException();
      }
      throw const ServerException();
    }
  }

  @override
  Future<AskSuggestions> getSuggestions() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/ask-record/suggestions',
      );
      final data = response.data;
      if (data == null) throw const ServerException();
      return AskSuggestionsModel.fromJson(data);
    } on DioException {
      throw const ServerException();
    }
  }

  @override
  Future<void> rate({
    required String answerId,
    required String installId,
    required AskRating rating,
  }) async {
    try {
      await _dio.post<void>(
        '/ask-record/$answerId/feedback',
        data: {
          'installId': installId,
          'rating': switch (rating) {
            AskRating.good => 'GOOD',
            AskRating.bad => 'BAD',
          },
        },
        options: Options(
          // 409(이미 평가함)는 앞서 보낸 평가가 남아 있다는 뜻이라 성공으로 본다.
          validateStatus: (status) =>
              status != null && (status == 409 || status ~/ 100 == 2),
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) throw const NotFoundException();
      throw const ServerException();
    }
  }
}
