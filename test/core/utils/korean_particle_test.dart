import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/utils/korean_particle.dart';

void main() {
  test('uses 로 after a vowel or ㄹ and 으로 after other final consonants', () {
    expect(withRo('한화'), '한화로');
    expect(withRo('롯데'), '롯데로');
    expect(withRo('서울'), '서울로');
    expect(withRo('두산'), '두산으로');
    expect(withRo('삼성'), '삼성으로');
    expect(withRo('키움'), '키움으로');
  });

  test('uses 로 after English team names, read ending in a vowel', () {
    expect(withRo('LG'), 'LG로');
    expect(withRo('KT'), 'KT로');
    expect(withRo('KIA'), 'KIA로');
    expect(withRo('SSG'), 'SSG로');
    expect(withRo('NC'), 'NC로');
  });
}
