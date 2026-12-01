import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/batter_record.dart';
import '../repositories/record_repository.dart';

class GetBatterRecordsParams {
  const GetBatterRecordsParams({this.seasonYear, this.limit});

  final int? seasonYear;

  /// 없으면 서버 기본값(20명).
  final int? limit;
}

final class GetBatterRecords
    extends UseCase<List<BatterRecord>, GetBatterRecordsParams> {
  const GetBatterRecords(this._repository);

  final RecordRepository _repository;

  @override
  Future<Result<List<BatterRecord>>> call(GetBatterRecordsParams params) {
    return _repository.getBatterRecords(
      seasonYear: params.seasonYear,
      limit: params.limit,
    );
  }
}
