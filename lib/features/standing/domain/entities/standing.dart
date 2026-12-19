import 'package:equatable/equatable.dart';

import '../../../../core/utils/rate_label.dart';

class Standing extends Equatable {
  const Standing({
    required this.seasonYear,
    required this.teamCode,
    required this.teamName,
    required this.rank,
    required this.gamesPlayed,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.gamesBehind,
    required this.streak,
    required this.last10,
    required this.homeRecord,
    required this.awayRecord,
  });

  final int seasonYear;
  final String teamCode;
  final String teamName;
  final int rank;
  final int gamesPlayed;
  final int wins;
  final int losses;
  final int draws;
  final String winRate;
  final String? gamesBehind;
  final String? streak;
  final String? last10;
  final String? homeRecord;
  final String? awayRecord;

  /// 표시용 짧은 팀명 (예: "LG 트윈스" -> "LG"). "kt wiz"처럼 구단이 의도적으로
  /// 소문자로 표기하는 브랜드도 있어, 다른 팀과 시각적으로 통일되도록
  /// toUpperCase()를 적용한다 (한글은 대소문자 개념이 없어 영향 없음).
  String get teamVisibleName => teamName.split(' ').first.toUpperCase();

  /// 예: `2위`
  String get rankLabel => '$rank위';

  /// 순위 탭 위쪽 면 MY팀 줄의 앞부분. 예: `MY팀 LG`.
  String get myTeamTitle => 'MY팀 $teamVisibleName';

  /// 가을야구에 들어가는 순위인지 (5위까지). 순위표에서 그 아래에 선을 긋는다.
  bool get isPostseasonRank => rank <= postseasonCutoff;

  /// 가을야구에 나가는 마지막 순위.
  static const postseasonCutoff = 5;

  /// 홈 위쪽 면 둘째 줄. 예: `1.5경기 차 · 2연승`, 1위면 `4연승`. 둘 다 없으면 null.
  String? get heroSubLabel {
    final parts = [gamesBehindShortLabel, streakLabel].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// 홈 위쪽 면의 게임차. 예: `1.5경기 차` (KAN-179 B1). 1위이거나 값이 없으면 null.
  String? get gamesBehindShortLabel {
    final label = gamesBehindLabel;
    if (label == null) return null;
    return '${gamesBehind!.trim()}경기 차';
  }

  /// MY팀 카드의 게임차 (KAN-153 B1). 1위이거나 값이 없으면 null.
  String? get gamesBehindLabel {
    final gb = gamesBehind?.trim() ?? '';
    if (rank == 1 || gb.isEmpty || gb == '-' || double.tryParse(gb) == 0) {
      return null;
    }
    return '게임차 $gb';
  }

  /// MY팀 카드의 연승·연패. 예: `2연승`, `3연패`. 한 경기뿐인 1승·1패,
  /// 무승부, 알 수 없는 모양은 null. KBO 순위표 연속 칸은 `2승`·`3패`로 오고,
  /// `2연승` 모양도 받는다.
  String? get streakLabel {
    final match = RegExp(
      r'^(\d+)\s*연?\s*(승|패)$',
    ).firstMatch(streak?.trim() ?? '');
    if (match == null) return null;
    final count = int.parse(match.group(1)!);
    if (count < 2) return null;
    return '$count연${match.group(2)}';
  }

  /// 순위표 승률 칸. 예: `.603` (앞의 0을 뺀다).
  String get winRateText => trimLeadingZero(winRate);

  /// 순위표 게임차 칸. 1위이거나 값이 없으면 `-`.
  String get gamesBehindText {
    final gb = gamesBehind?.trim() ?? '';
    if (rank == 1 || gb.isEmpty || double.tryParse(gb) == 0) return '-';
    return gb;
  }

  /// 순위 탭 위쪽 면의 시즌 표시. 예: `2026 정규시즌`.
  String get seasonTitle => '$seasonYear 정규시즌';

  /// 지금 이어지는 연승·연패. 예: `2승 중`, `1패 중` (KAN-179 예상도 full/05).
  /// KBO 연속 칸 `2승`과 `2연승` 모양을 받고, 모르는 모양이면 null.
  String? get ongoingStreakLabel {
    final match = RegExp(
      r'^(\d+)\s*연?\s*(승|패|무)$',
    ).firstMatch(streak?.trim() ?? '');
    if (match == null) return null;
    return '${match.group(1)}${match.group(2)} 중';
  }

  /// 최근 10경기. 예: `최근 10경기 7승 3패`, 무승부가 있으면 `6승 1무 3패`.
  /// KBO 표기 `7승0무3패`를 띄어 쓰고, 모르는 모양이면 받은 글자 그대로 붙인다.
  String? get last10Label {
    final raw = last10?.replaceAll(' ', '') ?? '';
    if (raw.isEmpty) return null;
    int count(String unit) =>
        int.tryParse(RegExp('(\\d+)$unit').firstMatch(raw)?.group(1) ?? '') ??
        0;
    if (!RegExp(r'^(\d+[승무패])+$').hasMatch(raw)) return '최근 10경기 $raw';
    final draws = count('무');
    final text = draws > 0
        ? '${count('승')}승 $draws무 ${count('패')}패'
        : '${count('승')}승 ${count('패')}패';
    return '최근 10경기 $text';
  }

  /// 순위 탭 위쪽 면 MY팀 줄의 뒷부분 (B6, 표에 없는 연승·최근 10경기만).
  /// 예: `2승 중 · 최근 10경기 7승 3패`. 둘 다 없으면 null.
  String? get standingsHeroLine {
    final parts = [ongoingStreakLabel, last10Label].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// 연승이면 강조색으로 보인다.
  bool get isWinStreak => streakLabel?.endsWith('승') ?? false;

  @override
  List<Object?> get props => [
    seasonYear,
    teamCode,
    teamName,
    rank,
    gamesPlayed,
    wins,
    losses,
    draws,
    winRate,
    gamesBehind,
    streak,
    last10,
    homeRecord,
    awayRecord,
  ];
}
