import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/features/player/data/datasources/player_remote_data_source.dart';
import 'package:jikgwan/features/player/presentation/providers/player_providers.dart';
import 'package:jikgwan/features/player/presentation/screens/player_section.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

void main() {
  testWidgets('shows the dummy player roster', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
          playerRemoteDataSourceProvider.overrideWithValue(
            const PlayerDummyDataSource(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: PlayerSection())),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('선수 이름'), findsOneWidget);
    expect(find.text('전체 선수'), findsOneWidget);
    expect(find.text('선수 투1', findRichText: true), findsWidgets);
    expect(find.textContaining(' · 투수 · No.'), findsWidgets);
  });

  testWidgets('team and position chips change the list title', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('투수'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('투수'), findsNWidgets(2)); // 칩과 제목

    await tester.tap(find.text('LG'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('LG 투수'), findsOneWidget);
  });

  testWidgets('search highlights the name and offers a clear button', (
    tester,
  ) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextField), '투1');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('검색 결과'), findsOneWidget);
    expect(find.byTooltip('검색어 지우기'), findsOneWidget);

    await tester.tap(find.byTooltip('검색어 지우기'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('전체 선수'), findsOneWidget);
    expect(find.byTooltip('검색어 지우기'), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
        playerRemoteDataSourceProvider.overrideWithValue(
          const PlayerDummyDataSource(),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: PlayerSection())),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}
