import 'package:equatable/equatable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/entry_notice.dart';
import '../repositories/entry_notice_repository.dart';

final class EntryNoticeQuery extends Equatable {
  const EntryNoticeQuery({required this.platform, required this.appVersion});

  /// `android` 또는 `ios`.
  final String platform;

  /// 앱 버전 이름 (예: 2.1.0).
  final String appVersion;

  @override
  List<Object?> get props => [platform, appVersion];
}

final class GetActiveEntryNotice
    extends UseCase<EntryNotice?, EntryNoticeQuery> {
  const GetActiveEntryNotice(this._repository);

  final EntryNoticeRepository _repository;

  @override
  Future<Result<EntryNotice?>> call(EntryNoticeQuery params) {
    return _repository.getActiveNotice(
      platform: params.platform,
      appVersion: params.appVersion,
    );
  }
}
