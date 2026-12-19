import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/team_preview_stats.dart';

TeamPreviewStats _stats(String? recentForm) => TeamPreviewStats(
  record: null,
  recentForm: recentForm,
  era: null,
  battingAverage: null,
  avgRunsScored: null,
  avgRunsAllowed: null,
);

void main() {
  group('recentFormCodes', () {
    test('reads the KBO text and spaced codes', () {
      expect(_stats('승패무승패').recentFormCodes, ['W', 'L', 'D', 'W', 'L']);
      expect(_stats('W W L').recentFormCodes, ['W', 'W', 'L']);
    });

    test('is null for missing or unknown text', () {
      expect(_stats(null).recentFormCodes, isNull);
      expect(_stats('').recentFormCodes, isNull);
      expect(_stats('3승 2패').recentFormCodes, isNull);
    });
  });
}
