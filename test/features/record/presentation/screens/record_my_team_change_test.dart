import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/app.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/features/game/data/datasources/game_remote_data_source.dart';
import 'package:jikgwan/features/game/presentation/providers/game_providers.dart';
import 'package:jikgwan/features/record/data/datasources/record_remote_data_source.dart';
import 'package:jikgwan/features/record/data/models/batter_record_model.dart';
import 'package:jikgwan/features/record/data/models/pitcher_record_model.dart';
import 'package:jikgwan/features/record/presentation/providers/record_providers.dart';
import 'package:jikgwan/features/standing/data/datasources/standing_remote_data_source.dart';
import 'package:jikgwan/features/standing/presentation/providers/standing_providers.dart';
import 'package:jikgwan/features/team/data/datasources/team_remote_data_source.dart';
import 'package:jikgwan/features/team/presentation/providers/team_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo();

  @override
  Future<bool> get isConnected async => true;
}

/// 운영처럼 줄이 화면 밖까지 이어지는 타자 기록 30명.
class _LongRecords implements RecordRemoteDataSource {
  const _LongRecords();

  @override
  Future<List<BatterRecordModel>> getBatterRecords({
    int? seasonYear,
    int? limit,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return [
      for (var rank = 1; rank <= 30; rank++)
        BatterRecordModel(
          rank: rank,
          playerId: rank,
          playerName: '타자 $rank',
          teamCode: 'LG',
          teamName: 'LG 트윈스',
          avg: '.300',
          games: 120,
          homeRuns: 20,
          rbi: 89,
        ),
    ];
  }

  @override
  Future<List<PitcherRecordModel>> getPitcherRecords({
    int? seasonYear,
    int? limit,
  }) async => const [];
}

void main() {
  // 기록 탭을 연 뒤 MY팀을 바꾸면 접근성 트리를 다시 만들다가 Flutter가
  // `Null check operator used on a null value`를 던졌다 (KAN-185, ERRORS.md
  // 2026-12-28). 탭 셸과 시트가 함께 있어야 나므로 앱 전체로 확인한다.
  testWidgets('기록 탭을 연 뒤 MY팀을 바꿔도 접근성 오류가 없다', (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final sharedPreferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          networkInfoProvider.overrideWithValue(const _FakeNetworkInfo()),
          gameRemoteDataSourceProvider.overrideWithValue(
            const GameDummyDataSource(),
          ),
          standingRemoteDataSourceProvider.overrideWithValue(
            const StandingDummyDataSource(),
          ),
          teamRemoteDataSourceProvider.overrideWithValue(
            const TeamDummyDataSource(),
          ),
          recordRemoteDataSourceProvider.overrideWithValue(
            const _LongRecords(),
          ),
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        ],
        child: const App(),
      ),
    );
    Future<void> settle() async {
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    await settle();
    await tester.tap(find.text('기록'));
    await settle();

    await tester.tap(
      find.descendant(of: find.byType(AppBar), matching: find.text('MY팀 고르기')),
    );
    await settle();
    await tester.tap(
      find.descendant(of: find.byType(BottomSheet), matching: find.text('한화')),
    );
    await settle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('MY팀 고르기'), findsNothing);
    expect(tester.takeException(), isNull);
    // 줄마다 한 항목으로 읽고 누를 수 있어야 한다.
    expect(
      tester.getSemantics(find.text('타자 1')),
      isSemantics(
        label: '1위, 타자 1, LG, 타율 .300, 홈런 20, 타점 89',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(find.semantics.byLabel(RegExp(r'^2위, 타자 2, ')), findsOne);
  });
}
