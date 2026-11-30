import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/usage_event.dart';
import '../../domain/repositories/usage_event_repository.dart';
import '../datasources/usage_event_local_data_source.dart';
import '../datasources/usage_event_remote_data_source.dart';
import '../models/usage_event_model.dart';

class UsageEventRepositoryImpl implements UsageEventRepository {
  UsageEventRepositoryImpl({
    required this._local,
    required this._remote,
    required this._networkInfo,
    required this._now,
  });

  /// 기기에 쌓아 두는 최대 개수. 넘치면 오래된 것부터 버린다.
  static const maxQueueSize = 500;

  /// 한 번에 보내는 최대 개수 (서버 명세 1~100개).
  static const batchSize = 100;

  /// 한 번 flush에 보내는 최대 묶음 수. 서버의 installId별 분당 20회 제한보다 작게 둔다.
  static const maxBatchesPerFlush = 5;

  /// 서버는 7일보다 오래된 이벤트를 받지 않으므로 보내기 전에 버린다.
  static const maxEventAge = Duration(days: 7);

  final UsageEventLocalDataSource _local;
  final UsageEventRemoteDataSource _remote;
  final NetworkInfo _networkInfo;
  final DateTime Function() _now;

  late final List<UsageEventModel> _queue = _local.readQueue();
  Future<Result<int>>? _inFlight;

  @override
  int get pendingCount => _queue.length;

  @override
  void enqueue(UsageEvent event) {
    _queue.add(UsageEventModel.fromEntity(event));
    if (_queue.length > maxQueueSize) {
      _queue.removeRange(0, _queue.length - maxQueueSize);
    }
    _persist();
  }

  @override
  Future<Result<int>> flush() {
    // 타이머와 백그라운드 진입이 겹쳐도 같은 이벤트를 두 번 보내지 않는다.
    return _inFlight ??= _flush().whenComplete(() => _inFlight = null);
  }

  Future<Result<int>> _flush() async {
    final oldest = _now().toUtc().subtract(maxEventAge);
    final before = _queue.length;
    _queue.removeWhere((event) => event.occurredAt.isBefore(oldest));
    if (_queue.length != before) _persist();
    if (_queue.isEmpty) return const Ok(0);

    if (!await _networkInfo.isConnected) return const Err(NetworkFailure());

    var sent = 0;
    for (var i = 0; i < maxBatchesPerFlush && _queue.isNotEmpty; i++) {
      final batch = _queue.take(batchSize).toList();
      try {
        await _remote.send(batch);
        sent += batch.length;
      } on InvalidRequestException {
        // 다시 보내도 거절되므로 버린다 (KAN-43 명세의 앱 처리 규칙).
      } on ServerException {
        return const Err(ServerFailure());
      }
      // 보내는 동안 enqueue로 붙거나 상한으로 밀려난 이벤트가 있어도 보낸 것만 지운다.
      final sentIds = {for (final event in batch) event.eventId};
      _queue.removeWhere((event) => sentIds.contains(event.eventId));
      _persist();
    }
    return Ok(sent);
  }

  void _persist() {
    // 저장 실패는 다음 enqueue/flush에서 다시 저장된다. 앱 사용을 막지 않는다.
    _local.writeQueue(List.of(_queue)).ignore();
  }
}
