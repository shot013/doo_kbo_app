import 'package:equatable/equatable.dart';

/// 진입 차단 공지 종류 (KAN-100 명세 v1의 `type`).
enum EntryNoticeType {
  maintenance('maintenance'),
  forceUpdate('force_update'),
  etc('etc');

  const EntryNoticeType(this.code);

  /// 서버와 지표 이벤트에서 쓰는 값.
  final String code;

  /// 모르는 값은 그 외로 본다. 띄울지는 서버가 정했으므로 막는 것은 그대로 한다.
  static EntryNoticeType fromCode(String? code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return etc;
  }
}

/// 앱 진입을 막는 공지 하나 (정책서 4.6). 띄울지는 서버가 정한다.
class EntryNotice extends Equatable {
  const EntryNotice({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.startsAt,
    this.endsAt,
  });

  final int id;
  final EntryNoticeType type;
  final String title;
  final String message;

  /// 노출 기간 시작·종료 (UTC). 각각 없을 수 있다.
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// 확인을 누르면 스토어를 열어야 하는지.
  bool get opensStore => type == EntryNoticeType.forceUpdate;

  /// 팝업 버튼 글자. 강제 업데이트는 스토어로 가므로 `업데이트`(KAN-179 예상도
  /// dialog-update), 나머지는 `확인`.
  String get confirmLabel => opensStore ? '업데이트' : '확인';

  /// 팝업의 "점검 시간". 점검이고 시작과 종료가 모두 있을 때만 한국 시간으로
  /// 보인다. 예: `12월 3일(목) 02:00 ~ 06:00`, 날이 바뀌면
  /// `12월 3일(목) 23:00 ~ 12월 4일(금) 02:00`.
  String? get maintenancePeriodLabel {
    final start = startsAt;
    final end = endsAt;
    if (type != EntryNoticeType.maintenance || start == null || end == null) {
      return null;
    }
    final s = _toKst(start);
    final e = _toKst(end);
    final sameDay = s.year == e.year && s.month == e.month && s.day == e.day;
    final endLabel = sameDay ? _time(e) : '${_date(e)} ${_time(e)}';
    return '${_date(s)} ${_time(s)} ~ $endLabel';
  }

  static const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  /// 기기 시간대와 무관하게 한국 시간(UTC+9, 서머타임 없음)으로 바꾼다.
  static DateTime _toKst(DateTime time) =>
      time.toUtc().add(const Duration(hours: 9));

  static String _date(DateTime kst) =>
      '${kst.month}월 ${kst.day}일(${_weekdays[kst.weekday - 1]})';

  static String _time(DateTime kst) =>
      '${kst.hour.toString().padLeft(2, '0')}:'
      '${kst.minute.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [id, type, title, message, startsAt, endsAt];
}
