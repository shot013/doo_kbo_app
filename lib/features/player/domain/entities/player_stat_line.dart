import 'package:equatable/equatable.dart';

import '../../../../core/utils/innings_label.dart';

/// 선수 상세 화면에 표시할 범용 스탯 한 줄(예: "타율" / ".320").
class PlayerStatLine extends Equatable {
  const PlayerStatLine({required this.label, required this.value});

  final String label;
  final String value;

  /// 화면에 보일 값. 이닝은 서버의 KBO 표기(`56.1`)를 분수(`56⅓`)로 바꾼다.
  String get displayValue => label == '이닝' ? formatInnings(value) : value;

  @override
  List<Object?> get props => [label, value];
}
