import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/entry_notice.dart';
import '../../domain/repositories/entry_notice_repository.dart';
import '../datasources/entry_notice_remote_data_source.dart';

class EntryNoticeRepositoryImpl implements EntryNoticeRepository {
  const EntryNoticeRepositoryImpl(this._remoteDataSource, this._networkInfo);

  final EntryNoticeRemoteDataSource _remoteDataSource;
  final NetworkInfo _networkInfo;

  @override
  Future<Result<EntryNotice?>> getActiveNotice({
    required String platform,
    required String appVersion,
  }) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const Err(NetworkFailure());
      }
      final notice = await _remoteDataSource.getActiveNotice(
        platform: platform,
        appVersion: appVersion,
      );
      return Ok(notice);
    } on ServerException catch (e) {
      return Err(ServerFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }
}
