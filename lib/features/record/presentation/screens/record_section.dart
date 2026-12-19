import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/toggle_chip.dart';
import '../../../standing/presentation/providers/standing_providers.dart';
import '../../domain/entities/record_category.dart';
import '../providers/record_providers.dart';
import '../widgets/batter_record_table.dart';
import '../widgets/pitcher_record_table.dart';

/// 기록 탭 (KAN-179 B9, 예상도 full/06 records-*). 위쪽 면에 제목·시즌과 타자·투수
/// 나눔 버튼, 그 아래 `타율 순위`·`평균자책 순위` 표 카드. 표 위 안내 문구는
/// 없앴다(A4).
class RecordSection extends ConsumerWidget {
  const RecordSection({super.key});

  /// 시즌 기록이 아직 없을 때(새 시즌 개막 전).
  static const emptyMessage = '아직 이번 시즌 기록이 없어요';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(recordCategoryProvider);
    // 기록 응답에는 시즌이 없어 순위 응답의 시즌(같은 현재 시즌)을 보인다.
    final season = ref
        .watch(standingListProvider)
        .whenOrNull(data: (standings) => standings.firstOrNull?.seasonTitle);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        HeroPanel(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '기록',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (season != null)
                      Text(season, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SegmentedTabs(
                onHero: true,
                labels: [
                  for (final category in RecordCategory.values)
                    category.tabLabel,
                ],
                selected: category.index,
                onSelect: (index) => ref
                    .read(recordCategoryProvider.notifier)
                    .select(RecordCategory.values[index]),
              ),
            ],
          ),
        ),
        SectionHeader(
          title: category.rankingTitle,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
        ),
        switch (category) {
          RecordCategory.batting => _Leaderboard(
            records: ref.watch(batterRecordListProvider),
            table: (records) => BatterRecordTable(records: records),
            onRetry: () => ref.invalidate(batterRecordListProvider),
          ),
          RecordCategory.pitching => _Leaderboard(
            records: ref.watch(pitcherRecordListProvider),
            table: (records) => PitcherRecordTable(records: records),
            onRetry: () => ref.invalidate(pitcherRecordListProvider),
          ),
        },
        const BottomNavSpacer(),
      ],
    );
  }
}

class _Leaderboard<T> extends StatelessWidget {
  const _Leaderboard({
    required this.records,
    required this.table,
    required this.onRetry,
  });

  final AsyncValue<List<T>> records;
  final Widget Function(List<T> records) table;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return records.when(
      data: (records) => records.isEmpty
          ? const EmptyStateCard(title: RecordSection.emptyMessage)
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AppCard(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: table(records),
              ),
            ),
      loading: () => const SkeletonCard(lines: 8),
      error: (error, stackTrace) =>
          ErrorRetryCard(error: error, what: '기록', onRetry: onRetry),
    );
  }
}
