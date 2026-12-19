import 'package:equatable/equatable.dart';

class TeamPreviewStats extends Equatable {
  const TeamPreviewStats({
    required this.record,
    required this.recentForm,
    required this.era,
    required this.battingAverage,
    required this.avgRunsScored,
    required this.avgRunsAllowed,
  });

  final String? record;
  final String? recentForm;
  final String? era;
  final String? battingAverage;
  final String? avgRunsScored;
  final String? avgRunsAllowed;

  /// 최근 5경기를 승패 칸으로 그릴 결과 코드 `W`/`L`/`D` (KAN-179 B10). 서버는
  /// KBO 표기 그대로 `승패승승패`처럼 주고, 띄어 쓴 `W L W`도 받는다. 모르는
  /// 글자가 섞이면 null을 돌려 글자 그대로 보이게 한다.
  List<String>? get recentFormCodes {
    final form = recentForm;
    if (form == null) return null;
    final codes = <String>[];
    for (final char in form.replaceAll(RegExp(r'\s'), '').split('')) {
      final code = switch (char) {
        '승' || 'W' => 'W',
        '패' || 'L' => 'L',
        '무' || 'D' => 'D',
        _ => null,
      };
      if (code == null) return null;
      codes.add(code);
    }
    return codes.isEmpty ? null : codes;
  }

  @override
  List<Object?> get props => [
    record,
    recentForm,
    era,
    battingAverage,
    avgRunsScored,
    avgRunsAllowed,
  ];
}
