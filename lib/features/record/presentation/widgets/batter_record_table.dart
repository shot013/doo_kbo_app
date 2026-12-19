import 'package:flutter/material.dart';

import '../../domain/entities/batter_record.dart';
import 'record_leader_table.dart';

class BatterRecordTable extends StatelessWidget {
  const BatterRecordTable({super.key, required this.records});

  final List<BatterRecord> records;

  static const List<RecordColumn> columns = [
    // 칸 사이 간격(8 × 2)을 더해도 합이 예전 146을 넘지 않게 맞춘 폭이다.
    RecordColumn(label: '타율', width: 54, largeWidth: 56),
    RecordColumn(label: '홈런', width: 38, largeWidth: 36),
    RecordColumn(label: '타점', width: 38, largeWidth: 36),
  ];

  @override
  Widget build(BuildContext context) {
    return RecordLeaderTable(
      columns: columns,
      rows: [
        for (final record in records)
          RecordLeaderRow(
            rank: record.rank,
            playerId: record.playerId,
            playerName: record.playerName,
            teamCode: record.teamCode,
            teamName: record.teamVisibleName,
            values: [record.avg, '${record.homeRuns}', '${record.rbi}'],
            valueSemantics: [
              '타율 ${record.avg}',
              '홈런 ${record.homeRuns}',
              '타점 ${record.rbi}',
            ],
          ),
      ],
    );
  }
}
