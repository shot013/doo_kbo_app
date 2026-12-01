import '../../../../core/utils/result.dart';
import '../entities/entry_notice.dart';

abstract interface class EntryNoticeRepository {
  /// 지금 띄울 공지. 없으면 `Ok(null)`.
  Future<Result<EntryNotice?>> getActiveNotice({
    required String platform,
    required String appVersion,
  });
}
