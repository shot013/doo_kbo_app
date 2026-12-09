import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/utils/recent_form.dart';

void main() {
  test('shows W, L, D as 승, 패, 무 and keeps unknown codes', () {
    expect(recentResultLabel('W'), '승');
    expect(recentResultLabel('L'), '패');
    expect(recentResultLabel('D'), '무');
    expect(recentResultLabel('?'), '?');
  });

  test('only a win is highlighted', () {
    expect(isWinResult('W'), isTrue);
    expect(isWinResult('L'), isFalse);
    expect(isWinResult('D'), isFalse);
  });
}
