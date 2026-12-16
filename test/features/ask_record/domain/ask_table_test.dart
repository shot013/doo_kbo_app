import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_copy.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_outcome.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_table.dart';

AskTable _table(List<AskColumnType> types) => AskTable(
  columns: [
    for (final (i, type) in types.indexed) AskColumn(label: 'c$i', type: type),
  ],
  rows: [
    [for (var i = 0; i < types.length; i++) 'v$i'],
  ],
  hasMore: false,
);

const _text = AskColumnType.text;
const _number = AskColumnType.number;

void main() {
  group('AskTable.frozenColumnCount', () {
    test('freezes leading text columns up to two', () {
      expect(_table([_text, _text, _number, _number]).frozenColumnCount, 2);
      expect(_table([_text, _text, _text, _number]).frozenColumnCount, 2);
      expect(_table([_text, _number, _text]).frozenColumnCount, 1);
    });

    test('freezes nothing when the first column is a number', () {
      expect(_table([_number, _text]).frozenColumnCount, 0);
    });

    test('leaves one column to scroll when every column is text', () {
      expect(_table([_text, _text]).frozenColumnCount, 1);
      expect(_table([_text]).frozenColumnCount, 0);
    });
  });

  test('rowSemantics reads each value with its column name', () {
    const table = AskTable(
      columns: [
        AskColumn(label: '선수', type: _text),
        AskColumn(label: '홈런', type: _number),
      ],
      rows: [
        ['디아즈', '44'],
      ],
      hasMore: false,
    );
    expect(table.rowSemantics(0), '선수 디아즈, 홈런 44');
  });

  group('AskCopy', () {
    test(
      'puts the server season in the scope line and drops it when absent',
      () {
        expect(
          AskCopy.scopeLine('2026 시즌'),
          '2026 시즌의 순위, 타자·투수 기록, 경기 결과와 지금 선수 명단에서 찾아 드려요',
        );
        expect(
          AskCopy.scopeLine(null),
          '순위, 타자·투수 기록, 경기 결과와 지금 선수 명단에서 찾아 드려요',
        );
        expect(
          AskCopy.noRecordBody('2026 시즌'),
          startsWith('지금은 2026 시즌 기록만 있어요.'),
        );
        expect(AskCopy.noRecordBody(null), startsWith('질문을 다르게'));
      },
    );

    test('other questions skip the one just asked and keep three', () {
      const suggestions = ['a?', 'b?', 'c?', 'd?', 'e?'];
      expect(AskCopy.otherQuestions(suggestions, ' b? '), ['a?', 'c?', 'd?']);
      expect(AskCopy.otherQuestions(suggestions, null), ['a?', 'b?', 'c?']);
    });

    test('limit copy and countdown', () {
      expect(AskCopy.limitTitle(AskLimitKind.installDaily), '오늘 질문을 모두 썼어요');
      expect(AskCopy.limitTitle(AskLimitKind.globalDaily), '오늘 준비한 답이 모두 나갔어요');
      expect(AskCopy.retryCountdown(38), '38초 뒤에 다시 보낼 수 있어요');
      expect(AskCopy.retryCountdown(0), '다시 보내기');
      expect(AskLimitKind.ipMinute.locksInput, isFalse);
      expect(AskLimitKind.globalDaily.locksInput, isTrue);
    });
  });
}
