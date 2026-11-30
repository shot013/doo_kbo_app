final class ServerException implements Exception {
  const ServerException([this.message = '서버 오류가 발생했습니다.']);

  final String message;
}

final class CacheException implements Exception {
  const CacheException([this.message = '캐시 오류가 발생했습니다.']);

  final String message;
}

final class NotFoundException implements Exception {
  const NotFoundException([this.message = '요청한 정보를 찾을 수 없습니다.']);

  final String message;
}

/// 서버가 요청 형식이 틀렸다고 거절한 경우(429를 뺀 4xx). 다시 보내도 같은 결과다.
final class InvalidRequestException implements Exception {
  const InvalidRequestException([this.message = '요청 형식이 올바르지 않습니다.']);

  final String message;
}
