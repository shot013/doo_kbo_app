import 'package:equatable/equatable.dart';

import '../../../../core/constants/player_position.dart';
import '../../../../core/utils/team_name.dart';
import 'player_monthly_chart.dart';
import 'player_monthly_stat.dart';
import 'player_stat_line.dart';
import 'player_vs_batter_stat.dart';
import 'player_vs_pitcher_stat.dart';
import 'player_vs_team_stat.dart';

class PlayerDetail extends Equatable {
  const PlayerDetail({
    required this.id,
    required this.name,
    required this.teamCode,
    required this.teamName,
    required this.position,
    required this.backNumber,
    required this.statLines,
    required this.vsTeamStats,
    required this.vsPitcherStats,
    required this.vsBatterStats,
    this.seasonYear,
    this.monthlyBattingStats = const [],
    this.monthlyPitchingStats = const [],
  });

  final String id;
  final String name;
  final String teamCode;
  final String teamName;
  final PlayerPosition position;
  final int backNumber;
  final List<PlayerStatLine> statLines;
  final List<PlayerVsTeamStat> vsTeamStats;

  /// 상대 투수별 기록. 타자일 때만 값이 채워진다.
  final List<PlayerVsPitcherStat> vsPitcherStats;

  /// 상대 타자별 기록. 투수일 때만 값이 채워진다.
  final List<PlayerVsBatterStat> vsBatterStats;

  /// 응답이 담은 시즌(서버 SeasonService가 정한 값). 예전 서버는 주지 않는다.
  final int? seasonYear;

  /// 월별 타율 여섯 칸. 타자일 때만 채워지고, 그 시즌 출전이 없으면 빈 배열.
  final List<PlayerMonthlyBattingStat> monthlyBattingStats;

  /// 월별 평균자책 여섯 칸. 투수일 때만 채워지고, 그 시즌 출전이 없으면 빈 배열.
  final List<PlayerMonthlyPitchingStat> monthlyPitchingStats;

  bool get isPitcher => position == PlayerPosition.pitcher;

  /// 위쪽 면 오른쪽 팀 알약. 예: `한화`.
  String get teamVisibleName => shortTeamName(teamName);

  /// 위쪽 면 크게 보이는 첫 기록 줄(타자 타율, 투수 평균자책). 없으면 null.
  PlayerStatLine? get heroStat => statLines.firstOrNull;

  /// 큰 기록 위 글자. 예: `2026 타율`.
  String? heroStatCaption(DateTime now) {
    final stat = heroStat;
    if (stat == null) return null;
    return '${seasonYear ?? fallbackSeasonYear(now)} ${stat.label}';
  }

  /// 위로 내려 위쪽 면이 접혔을 때 이름 옆 글자. 예: `타율 .312`.
  String? get collapsedStatText {
    final stat = heroStat;
    return stat == null ? null : '${stat.label} ${stat.displayValue}';
  }

  /// 이름 아래 줄. 예: `한화 이글스 · 외야수 · No.51`, 투수는 뒤에 `· 27경기`
  /// (투수의 경기 수는 아래 칸 대신 여기에 둔다, B5).
  String get heroMeta {
    final base = '$teamName · ${position.displayName} · No.$backNumber';
    final games = isPitcher ? _valueOf('경기') : null;
    return games == null ? base : '$base · $games경기';
  }

  /// 큰 기록 아래 한 줄 칸들 (B5). 타자 `경기·홈런·타점`, 투수 `승패·세이브·이닝·탈삼진`
  /// 순서로 두고, 서버가 그 밖의 줄을 주면 받은 순서대로 뒤에 붙인다.
  List<PlayerStatLine> get heroSubStats {
    final rest = statLines.skip(1).toList();
    final wins = _valueOf('승');
    final losses = _valueOf('패');
    final merged = <PlayerStatLine>[
      if (isPitcher && wins != null && losses != null)
        PlayerStatLine(label: '승패', value: '$wins승 $losses패'),
      for (final line in rest)
        if (!(isPitcher &&
            (line.label == '경기' ||
                (wins != null &&
                    losses != null &&
                    (line.label == '승' || line.label == '패')))))
          line,
    ];
    final order = isPitcher
        ? const ['승패', '세이브', '이닝', '탈삼진']
        : const ['경기', '홈런', '타점'];
    int rank(PlayerStatLine line) {
      final index = order.indexOf(line.label);
      return index < 0 ? order.length : index;
    }

    // 같은 순위끼리는 받은 순서를 지키도록 안정 정렬.
    final indexed = merged.indexed.toList()
      ..sort((a, b) {
        final byRank = rank(a.$2).compareTo(rank(b.$2));
        return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
      });
    return [for (final (_, line) in indexed) line];
  }

  /// 상대 기록 첫 칸 제목. 예: `구단별 안타율`.
  String get vsTeamTitle => isPitcher ? '구단별 피안타율' : '구단별 안타율';

  /// 상대 기록 둘째 칸 나눔 버튼 글자. 예: `상대 투수별`.
  String get vsPlayerTabLabel => isPitcher ? '상대 타자별' : '상대 투수별';

  /// 상대 기록 둘째 칸 제목. 예: `상대 투수별 안타율`.
  String get vsPlayerTitle => isPitcher ? '상대 타자별 삼진율' : '상대 투수별 안타율';

  /// 상대 선수별 기록이 있는지 (타자는 상대 투수별, 투수는 상대 타자별).
  bool get hasVsPlayerStats =>
      isPitcher ? vsBatterStats.isNotEmpty : vsPitcherStats.isNotEmpty;

  String? _valueOf(String label) {
    for (final line in statLines) {
      if (line.label == label) return line.value;
    }
    return null;
  }

  /// 월별 그래프. 월별 기록이 없으면 null(카드를 숨긴다).
  /// 점선은 시즌 기록 카드의 값을 그대로 쓴다(월별 합산으로 다시 계산하지 않음).
  PlayerMonthlyChart? monthlyChart(DateTime now) {
    final seasonLabel = isPitcher ? '평균자책' : '타율';
    String? seasonValue;
    for (final line in statLines) {
      if (line.label == seasonLabel) seasonValue = line.value;
    }
    return PlayerMonthlyChart.build(
      stats: isPitcher ? monthlyPitchingStats : monthlyBattingStats,
      isPitching: isPitcher,
      seasonYear: seasonYear ?? fallbackSeasonYear(now),
      seasonValueText: seasonValue,
      now: now,
    );
  }

  /// 서버가 시즌을 주지 않을 때의 대신 값. 한국 시간 3월 전이면 지난 시즌.
  static int fallbackSeasonYear(DateTime now) {
    final today = now.toUtc().add(const Duration(hours: 9));
    return today.month < 3 ? today.year - 1 : today.year;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    teamCode,
    teamName,
    position,
    backNumber,
    statLines,
    vsTeamStats,
    vsPitcherStats,
    vsBatterStats,
    seasonYear,
    monthlyBattingStats,
    monthlyPitchingStats,
  ];
}
