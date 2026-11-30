import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/usage_event_model.dart';

/// 보내지 못한 사용 지표 이벤트와 설치 id를 기기에 둔다.
abstract interface class UsageEventLocalDataSource {
  List<UsageEventModel> readQueue();

  Future<void> writeQueue(List<UsageEventModel> events);

  /// 설치마다 한 번 만드는 익명 id. 없으면 [create]로 만들어 저장한다.
  String installId(String Function() create);
}

class UsageEventLocalDataSourceImpl implements UsageEventLocalDataSource {
  const UsageEventLocalDataSourceImpl(this._preferences);

  static const queueKey = 'usage_events_queue';
  static const installIdKey = 'usage_install_id';

  final SharedPreferences _preferences;

  @override
  List<UsageEventModel> readQueue() {
    final raw = _preferences.getString(queueKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>) ?UsageEventModel.tryFromJson(item),
      ];
    } catch (error) {
      // 깨진 큐는 버리고 새로 시작한다. 지표는 잃어도 앱 사용에 영향이 없다.
      debugPrint('[usage] 저장된 이벤트를 읽지 못해 버립니다: $error');
      return [];
    }
  }

  @override
  Future<void> writeQueue(List<UsageEventModel> events) async {
    if (events.isEmpty) {
      await _preferences.remove(queueKey);
      return;
    }
    await _preferences.setString(
      queueKey,
      jsonEncode([for (final event in events) event.toJson()]),
    );
  }

  @override
  String installId(String Function() create) {
    final saved = _preferences.getString(installIdKey);
    if (saved != null && saved.isNotEmpty) return saved;
    final created = create();
    // 저장에 실패해도 이번 실행 동안은 같은 id를 쓴다.
    _preferences.setString(installIdKey, created).ignore();
    return created;
  }
}
