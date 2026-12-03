import 'package:flutter/material.dart';

import '../../domain/entities/pitcher_record.dart';
import 'record_leader_table.dart';

class PitcherRecordTable extends StatelessWidget {
  const PitcherRecordTable({super.key, required this.records});

  final List<PitcherRecord> records;

  static const List<RecordColumn> columns = [
    RecordColumn(label: '평균자책', flex: 10),
    RecordColumn(label: '승패', flex: 13),
    RecordColumn(label: '세이브', flex: 8),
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
            teamName: record.teamName,
            values: [record.era, record.winLossText, '${record.saves}'],
            valueSemantics: [
              '평균자책 ${record.era}',
              record.winLossText,
              '세이브 ${record.saves}',
            ],
          ),
      ],
    );
  }
}
