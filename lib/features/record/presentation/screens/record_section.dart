import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../ask_record/presentation/screens/ask_record_screen.dart';
import '../../../ask_record/presentation/widgets/ask_entry_card.dart';
import '../../domain/entities/record_category.dart';
import '../providers/record_providers.dart';
import '../widgets/batter_record_table.dart';
import '../widgets/pitcher_record_table.dart';
import '../widgets/record_category_toggle.dart';
import '../widgets/record_tap_hint.dart';

class RecordSection extends ConsumerWidget {
  const RecordSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(recordCategoryProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '기록',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          // 기록 질문 진입 카드(A안). 표가 불러오는 중·오류·0건이어도 늘 보인다.
          AskEntryCard(
            onTap: () => context.pushNamed(AskRecordScreen.routeName),
          ),
          const SizedBox(height: 16),
          const RecordCategoryToggle(),
          switch (category) {
            RecordCategory.batting => _Leaderboard(
              records: ref.watch(batterRecordListProvider),
              table: (records) => BatterRecordTable(records: records),
            ),
            RecordCategory.pitching => _Leaderboard(
              records: ref.watch(pitcherRecordListProvider),
              table: (records) => PitcherRecordTable(records: records),
            ),
          },
          const BottomNavSpacer(),
        ],
      ),
    );
  }
}

/// 기록이 1건 이상일 때만 표 위에 안내 문구를 둔다(토글 아래 16, 표 위 10).
/// 불러오는 중·오류·0건은 안내 없이 지금 모양 그대로다 (예상도 05).
class _Leaderboard<T> extends StatelessWidget {
  const _Leaderboard({required this.records, required this.table});

  final AsyncValue<List<T>> records;
  final Widget Function(List<T> records) table;

  @override
  Widget build(BuildContext context) {
    return records.when(
      data: (records) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (records.isEmpty)
            const SizedBox(height: 20)
          else ...[
            const SizedBox(height: 16),
            const RecordTapHint(),
            const SizedBox(height: 10),
          ],
          AppCard(padding: const EdgeInsets.all(8), child: table(records)),
        ],
      ),
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 60, bottom: 40),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.textPrimary),
        ),
      ),
      error: (error, stackTrace) => Padding(
        padding: const EdgeInsets.only(top: 60, bottom: 40),
        child: Center(
          child: Text(
            error is AppFailure ? error.message : '기록 정보를 불러오지 못했습니다.',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
      ),
    );
  }
}
