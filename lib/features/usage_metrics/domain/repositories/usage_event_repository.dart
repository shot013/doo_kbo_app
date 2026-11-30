import '../../../../core/utils/result.dart';
import '../entities/usage_event.dart';

abstract interface class UsageEventRepository {
  /// 이벤트를 기기 큐에 넣는다. 상한을 넘으면 오래된 것부터 버린다.
  void enqueue(UsageEvent event);

  /// 기기 큐에 쌓인 이벤트 수.
  int get pendingCount;

  /// 쌓인 이벤트를 묶음으로 보내고, 보낸(또는 서버가 형식 오류로 거절한) 이벤트를
  /// 큐에서 지운다. 서버·네트워크 오류면 남겨 두고 [Err]를 돌려준다.
  Future<Result<int>> flush();
}
