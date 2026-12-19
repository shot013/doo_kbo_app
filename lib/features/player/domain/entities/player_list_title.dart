import '../../../../core/constants/player_position.dart';

/// 선수 탭 목록 제목 (KAN-179 예상도 players). 검색 중이면 `검색 결과`, 아니면
/// 고른 팀과 포지션으로 `LG 선수`, `LG 투수`, `투수`, `전체 선수`.
String playerListTitle({
  required bool searching,
  String? teamVisibleName,
  PlayerPosition? position,
}) {
  if (searching) return '검색 결과';
  final who = position?.displayName ?? '선수';
  if (teamVisibleName != null) return '$teamVisibleName $who';
  return position == null ? '전체 선수' : who;
}
