import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/ask_outcome.dart';

abstract interface class AskRecordLocalDataSource {
  AskLock? readLock();

  void writeLock(AskLock lock);
}

/// 하루 횟수 잠금을 기기에 둔다. 화면을 나갔다 들어와도 서버가 준 시각까지
/// 잠긴 모양으로 연다 (예상도 06 "횟수 초과 세 갈래"). 질문 글은 저장하지 않는다.
class AskRecordLocalDataSourceImpl implements AskRecordLocalDataSource {
  const AskRecordLocalDataSourceImpl(this._preferences);

  static const lockKindKey = 'ask_record_lock_kind';
  static const lockUntilKey = 'ask_record_lock_until';

  final SharedPreferences _preferences;

  @override
  AskLock? readLock() {
    final kind = switch (_preferences.getString(lockKindKey)) {
      'installDaily' => AskLimitKind.installDaily,
      'globalDaily' => AskLimitKind.globalDaily,
      _ => null,
    };
    final until = DateTime.tryParse(_preferences.getString(lockUntilKey) ?? '');
    if (kind == null || until == null) return null;
    return AskLock(kind: kind, until: until);
  }

  @override
  void writeLock(AskLock lock) {
    _preferences.setString(lockKindKey, lock.kind.name).ignore();
    _preferences
        .setString(lockUntilKey, lock.until.toUtc().toIso8601String())
        .ignore();
  }
}

/// 앱에 넣어 둔 추천 질문. 서버에서 받지 못할 때만 쓴다. 서버의
/// `ASK_RECORD_SUGGESTIONS`(정답 질문 세트로 확인한 유형)와 같게 둔다.
const kAskFallbackSuggestions = <String>[
  '올해 홈런 1위는 누구야?',
  '정규시즌 순위 알려줘',
  '타율 높은 타자 5명 알려줘',
  '세이브 제일 많이 한 투수는?',
  '한국시리즈 경기 결과 보여줘',
  '도루 제일 많이 한 선수는?',
];
