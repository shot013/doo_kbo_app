import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/ask_outcome.dart';
import '../repositories/ask_record_repository.dart';

final class AskRecordQuestion extends UseCase<AskOutcome, String> {
  const AskRecordQuestion(this._repository);

  final AskRecordRepository _repository;

  @override
  Future<Result<AskOutcome>> call(String params) => _repository.ask(params);
}

final class GetAskSuggestions extends UseCase<AskSuggestions, NoParams> {
  const GetAskSuggestions(this._repository);

  final AskRecordRepository _repository;

  @override
  Future<Result<AskSuggestions>> call(NoParams params) =>
      _repository.getSuggestions();
}

typedef RateAskAnswerParams = ({String answerId, AskRating rating});

final class RateAskAnswer extends UseCase<void, RateAskAnswerParams> {
  const RateAskAnswer(this._repository);

  final AskRecordRepository _repository;

  @override
  Future<Result<void>> call(RateAskAnswerParams params) =>
      _repository.rate(params.answerId, params.rating);
}
