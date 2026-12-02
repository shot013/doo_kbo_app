import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/record/domain/entities/batter_record.dart';
import 'package:jikgwan/features/record/presentation/providers/record_providers.dart';
import 'package:jikgwan/features/record/presentation/screens/record_section.dart';
import 'package:jikgwan/features/record/presentation/widgets/record_tap_hint.dart';

class _FakeBatters extends BatterRecordListNotifier {
  _FakeBatters(this._records);

  final List<BatterRecord> _records;

  @override
  Future<List<BatterRecord>> build() async => _records;
}

class _FailingBatters extends BatterRecordListNotifier {
  @override
  Future<List<BatterRecord>> build() async => throw Exception('boom');
}

Future<void> _pump(WidgetTester tester, BatterRecordListNotifier notifier) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [batterRecordListProvider.overrideWith(() => notifier)],
      child: const MaterialApp(home: Scaffold(body: RecordSection())),
    ),
  );
}

void main() {
  testWidgets('기록이 있으면 표 위에 안내 문구를 보인다', (tester) async {
    await _pump(
      tester,
      _FakeBatters(const [
        BatterRecord(
          rank: 1,
          playerId: 1,
          playerName: '양의지',
          teamCode: 'OB',
          teamName: '두산 베어스',
          avg: '.352',
          games: 120,
          homeRuns: 20,
          rbi: 89,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text(recordTapHintMessage), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(recordTapHintMessage)).dy,
      lessThan(tester.getTopLeft(find.text('순위')).dy),
    );
  });

  testWidgets('기록 0건이면 안내 문구를 숨긴다', (tester) async {
    await _pump(tester, _FakeBatters(const []));
    await tester.pumpAndSettle();

    expect(find.text('순위'), findsOneWidget);
    expect(find.text(recordTapHintMessage), findsNothing);
  });

  testWidgets('오류면 안내 문구를 숨긴다', (tester) async {
    await _pump(tester, _FailingBatters());
    await tester.pumpAndSettle();

    expect(find.text('기록 정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(find.text(recordTapHintMessage), findsNothing);
  });
}
