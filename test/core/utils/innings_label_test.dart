import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/utils/innings_label.dart';

void main() {
  group('formatInnings', () {
    test('KBO 소수 표기를 분수로 바꾼다', () {
      expect(formatInnings('56.1'), '56⅓');
      expect(formatInnings('9.2'), '9²⁄₃');
      expect(formatInnings('166.0'), '166');
      expect(formatInnings('166'), '166');
      expect(formatInnings('0.1'), '⅓');
      expect(formatInnings('0.2'), '²⁄₃');
      expect(formatInnings('0.0'), '0');
    });

    test('이미 분수로 온 값도 같은 모양으로 맞춘다', () {
      expect(formatInnings('56 1/3'), '56⅓');
      expect(formatInnings('2/3'), '²⁄₃');
    });

    test('알 수 없는 형식은 그대로 둔다', () {
      expect(formatInnings('-'), '-');
      expect(formatInnings('5.3'), '5.3');
      expect(formatInnings(''), '');
    });
  });

  test('spokenInnings는 읽을 수 있는 말로 바꾼다', () {
    expect(spokenInnings('28.1'), '28과 3분의 1');
    expect(spokenInnings('0.2'), '3분의 2');
    expect(spokenInnings('166.0'), '166');
  });
}
