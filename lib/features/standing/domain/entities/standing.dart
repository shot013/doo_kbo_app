import 'package:equatable/equatable.dart';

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
