import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/constants/kbo_teams.dart';

void main() {
  group('sortedForMyTeamPick', () {
    test('follows the MY team pick order', () {
      final codes = [
        'KT',
        'WO',
        'OB',
        'LG',
        'SS',
        'NC',
        'HT',
        'LT',
        'SK',
        'HH',
      ];
      expect(sortedForMyTeamPick(codes, (c) => c), kMyTeamPickOrder);
    });

    test('keeps unknown codes at the end in the order received', () {
      expect(sortedForMyTeamPick(['ZZ', 'OB', 'YY', 'lg'], (c) => c), [
        'lg',
        'OB',
        'ZZ',
        'YY',
      ]);
    });
  });
}
