import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/ask_outcome.dart';
import '../../domain/repositories/ask_record_repository.dart';
import '../datasources/ask_record_local_data_source.dart';
import '../datasources/ask_record_remote_data_source.dart';

class AskRecordRepositoryImpl implements AskRecordRepository {
  const AskRecordRepositoryImpl({
    required this._remote,
    required this._local,
    required this._networkInfo,
    required this._installId,
  });

  final AskRecordRemoteDataSource _remote;
  final AskRecordLocalDataSource _local;
  final NetworkInfo _networkInfo;

  /// 사용 지표와 같은 설치 id (서버가 설치당 하루 횟수를 센다).
  final String Function() _installId;

  @override
  Future<Result<AskOutcome>> ask(String question) async {
    if (!await _networkInfo.isConnected) return const Err(NetworkFailure());
    try {
      return Ok(await _remote.ask(installId: _installId(), question: question));
    } on AskLimitedException catch (e) {
      return Ok(
        AskLimited(
          kind: e.kind,
          retryAfter: Duration(seconds: e.retryAfterSeconds),
        ),
      );
    } on InvalidRequestException catch (e) {
      return Err(ServerFailure(e.message));
    } on ServerException catch (e) {
      return Err(ServerFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AskSuggestions>> getSuggestions() async {
    try {
      final suggestions = await _remote.getSuggestions();
      if (suggestions.questions.isNotEmpty) return Ok(suggestions);
      return Ok(
        AskSuggestions(
          questions: kAskFallbackSuggestions,
          seasonRange: suggestions.seasonRange,
        ),
      );
    } catch (_) {
      // 추천 질문을 받지 못해도 화면은 앱 목록으로 연다 (예상도 06).
      return const Ok(
        AskSuggestions(questions: kAskFallbackSuggestions, seasonRange: null),
      );
    }
  }

  @override
  Future<Result<void>> rate(String answerId, AskRating rating) async {
    if (!await _networkInfo.isConnected) return const Err(NetworkFailure());
    try {
      await _remote.rate(
        answerId: answerId,
        installId: _installId(),
        rating: rating,
      );
      return const Ok(null);
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } on ServerException catch (e) {
      return Err(ServerFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  AskLock? activeLock(DateTime now) {
    final lock = _local.readLock();
    return lock != null && lock.isActiveAt(now) ? lock : null;
  }

  @override
  void saveLock(AskLock lock) => _local.writeLock(lock);
}
