import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/home/domain/entities/recent_results_order.dart';

void main() {
  test('recentResultsTitle says yesterday only for the day before', () {
    final today = DateTime(2026, 4, 18, 12);
    expect(recentResultsTitle('2026-04-17', today: today), '어제 결과');
    expect(recentResultsTitle('2026-04-16', today: today), '최근 경기 결과');
    expect(recentResultsTitle(null, today: today), '최근 경기 결과');
  });
}
