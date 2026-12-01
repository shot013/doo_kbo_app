import '../../domain/entities/entry_notice.dart';

final class EntryNoticeModel extends EntryNotice {
  const EntryNoticeModel({
    required super.id,
    required super.type,
    required super.title,
    required super.message,
    super.startsAt,
    super.endsAt,
  });

  /// `GET /app-notices/active` 응답의 `notice` 객체.
  factory EntryNoticeModel.fromJson(Map<String, dynamic> json) {
    return EntryNoticeModel(
      id: (json['id'] as num).toInt(),
      type: EntryNoticeType.fromCode(json['type'] as String?),
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      startsAt: _parseTime(json['startsAt']),
      endsAt: _parseTime(json['endsAt']),
    );
  }

  static DateTime? _parseTime(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toUtc() : null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.code,
    'title': title,
    'message': message,
    'startsAt': startsAt?.toUtc().toIso8601String(),
    'endsAt': endsAt?.toUtc().toIso8601String(),
  };
}
