import '../../../../core/utils/result.dart';
import '../entities/ask_outcome.dart';

abstract interface class AskRecordRepository {
  /// 질문을 보낸다. 횟수 초과는 `Ok(AskLimited)`, 서버 오류·시간 초과는
  /// `Err(ServerFailure)`, 오프라인은 `Err(NetworkFailure)`.
  Future<Result<AskOutcome>> ask(String question);

  /// 추천 질문. 서버에서 받지 못하면 앱에 넣어 둔 목록을 준다(늘 Ok).
  Future<Result<AskSuggestions>> getSuggestions();

  /// 답 평가. 이미 평가한 답(409)도 성공으로 본다.
  Future<Result<void>> rate(String answerId, AskRating rating);

  /// 하루 횟수 잠금. 지난 잠금은 null.
  AskLock? activeLock(DateTime now);

  void saveLock(AskLock lock);
}
