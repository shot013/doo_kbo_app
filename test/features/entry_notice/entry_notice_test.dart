import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/entry_notice/domain/entities/entry_notice.dart';

EntryNotice _notice({
  EntryNoticeType type = EntryNoticeType.maintenance,
  DateTime? startsAt,
  DateTime? endsAt,
}) => EntryNotice(
  id: 1,
  type: type,
  title: '서버 점검 안내',
  message: '점검 중이에요.',
  startsAt: startsAt,
  endsAt: endsAt,
);

void main() {
  group('EntryNoticeType.fromCode', () {
    test('maps server codes', () {
      expect(
        EntryNoticeType.fromCode('maintenance'),
        EntryNoticeType.maintenance,
      );
      expect(
        EntryNoticeType.fromCode('force_update'),
        EntryNoticeType.forceUpdate,
      );
      expect(EntryNoticeType.fromCode('etc'), EntryNoticeType.etc);
    });

    test('treats unknown codes as etc', () {
      expect(EntryNoticeType.fromCode('new_kind'), EntryNoticeType.etc);
      expect(EntryNoticeType.fromCode(null), EntryNoticeType.etc);
    });
  });

  group('maintenancePeriodLabel', () {
    test('shows KST time range on the same day', () {
      // 2026-12-02T17:00Z = 12월 3일(목) 02:00 KST
      final notice = _notice(
        startsAt: DateTime.utc(2026, 12, 2, 17),
        endsAt: DateTime.utc(2026, 12, 2, 21),
      );
      expect(notice.maintenancePeriodLabel, '12월 3일(목) 02:00 ~ 06:00');
    });

    test('repeats the date when the range crosses midnight', () {
      final notice = _notice(
        startsAt: DateTime.utc(2026, 12, 3, 14),
        endsAt: DateTime.utc(2026, 12, 3, 17, 30),
      );
      expect(
        notice.maintenancePeriodLabel,
        '12월 3일(목) 23:00 ~ 12월 4일(금) 02:30',
      );
    });

    test('is null without both ends', () {
      expect(
        _notice(startsAt: DateTime.utc(2026, 12, 2)).maintenancePeriodLabel,
        isNull,
      );
      expect(
        _notice(endsAt: DateTime.utc(2026, 12, 2)).maintenancePeriodLabel,
        isNull,
      );
    });

    test('is null for other notice types', () {
      final notice = _notice(
        type: EntryNoticeType.etc,
        startsAt: DateTime.utc(2026, 12, 2, 17),
        endsAt: DateTime.utc(2026, 12, 2, 21),
      );
      expect(notice.maintenancePeriodLabel, isNull);
    });
  });

  test('only force update opens the store', () {
    expect(_notice(type: EntryNoticeType.forceUpdate).opensStore, isTrue);
    expect(_notice().opensStore, isFalse);
    expect(_notice(type: EntryNoticeType.etc).opensStore, isFalse);
  });

  test('confirmLabel is 업데이트 only for force update', () {
    expect(_notice(type: EntryNoticeType.forceUpdate).confirmLabel, '업데이트');
    expect(_notice().confirmLabel, '확인');
    expect(_notice(type: EntryNoticeType.etc).confirmLabel, '확인');
  });
}
