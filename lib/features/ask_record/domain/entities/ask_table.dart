import 'package:equatable/equatable.dart';

enum AskColumnType { text, number }

/// 근거 표의 열. [label]은 서버가 한글로 바꾼 머리글이다.
final class AskColumn extends Equatable {
  const AskColumn({required this.label, required this.type});

  final String label;
  final AskColumnType type;

  bool get isNumber => type == AskColumnType.number;

  @override
  List<Object?> get props => [label, type];
}

/// 답 카드의 근거 표 (KAN-164 응답의 columns, rows, hasMore). 값은 서버가 보낸
/// 글자 그대로 그린다(.352, 160⅓, 삼성). 빈 값은 [emptyCell]로 보인다.
final class AskTable extends Equatable {
  const AskTable({
    required this.columns,
    required this.rows,
    required this.hasMore,
  });

  static const emptyCell = '-';

  /// 넓은 표에서 왼쪽에 고정하는 앞쪽 글자 열의 최대 수 (예상도 06 S5).
  static const maxFrozenColumns = 2;

  final List<AskColumn> columns;

  /// 행마다 [columns]와 같은 수의 표시 글자.
  final List<List<String>> rows;

  /// 맞는 기록이 10줄보다 많아 잘렸는지.
  final bool hasMore;

  bool get isEmpty => columns.isEmpty || rows.isEmpty;

  /// 넓은 표에서 고정할 열 수: 맨 앞부터 이어진 글자 열(선수, 팀), 최대 2개.
  /// 모든 열이 글자면 가로로 밀 열이 남도록 하나를 덜 고정한다.
  int get frozenColumnCount {
    var count = 0;
    while (count < columns.length &&
        count < maxFrozenColumns &&
        !columns[count].isNumber) {
      count++;
    }
    if (count == columns.length) count = columns.length - 1;
    return count < 0 ? 0 : count;
  }

  /// 화면 읽기에서 한 줄을 "열 이름 값" 쌍으로 읽는다.
  String rowSemantics(int rowIndex) {
    final row = rows[rowIndex];
    return [
      for (var i = 0; i < columns.length && i < row.length; i++)
        '${columns[i].label} ${row[i]}',
    ].join(', ');
  }

  @override
  List<Object?> get props => [columns, rows, hasMore];
}
