import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../domain/entities/standing.dart';

/// 순위표 (KAN-179 B6, 예상도 full/05). 열은 순위·팀·승·패·무·승률·게임차,
/// 10팀이 한 화면에 들어가는 줄 높이 44, 줄 끝 화살표. MY팀 줄은 옅은 강조색으로 칠하고, 5위
/// 아래에 `가을야구 5위까지` 선을 긋는다. 팀 줄을 누르면 [onTeamTap](팀 상세).
/// 글자 크게에서는 로고와 무 열을 숨기고 칸 사이를 8 띄운다(리뷰 2차 N2).
class StandingTable extends StatelessWidget {
  const StandingTable({
    super.key,
    required this.standings,
    this.favoriteTeamCode,
    this.onTeamTap,
  });

  final List<Standing> standings;
  final String? favoriteTeamCode;
  final ValueChanged<String>? onTeamTap;

  static const postseasonLineLabel = '가을야구 ${Standing.postseasonCutoff}위까지';

  @override
  Widget build(BuildContext context) {
    final large = isLargeText(context);
    final rows = <Widget>[_HeaderRow(large: large)];
    for (final (index, standing) in standings.indexed) {
      final next = index + 1 < standings.length ? standings[index + 1] : null;
      rows.add(
        _StandingRow(
          standing: standing,
          isMyTeam: standing.teamCode == favoriteTeamCode,
          large: large,
          onTap: onTeamTap == null ? null : () => onTeamTap!(standing.teamCode),
        ),
      );
      if (standing.isPostseasonRank && next != null && !next.isPostseasonRank) {
        rows.add(const _PostseasonLine());
      }
    }
    return Column(children: rows);
  }
}

/// 열 너비. 글자 크게에서는 무 열을 빼고 그 자리를 순위·게임차에 나눠 준다
/// (`10`, `13.0`이 잘리지 않게). 그래도 넘치면 칸 안에서 글자를 줄인다.
abstract final class _Cols {
  static double rank(bool large) => large ? 30 : 26;
  static double wins(bool large) => large ? 28 : 34;
  static const double draws = 26;
  static double winRate(bool large) => large ? 46 : 50;
  static double gamesBehind(bool large) => large ? 44 : 42;
  static double gap(bool large) => large ? 4 : 0;
  static double chevron(bool large) => large ? 14 : 20;
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.large});

  final bool large;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _Cells(
        large: large,
        height: 36,
        rank: large ? '' : '순위',
        team: const Text('팀', style: style),
        wins: '승',
        losses: '패',
        draws: '무',
        winRate: '승률',
        gamesBehind: large ? '차' : '게임차',
        style: style,
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.standing,
    required this.isMyTeam,
    required this.large,
    required this.onTap,
  });

  final Standing standing;
  final bool isMyTeam;
  final bool large;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hero = HeroColors.of(context);
    final cells = _Cells(
      large: large,
      height: 44,
      rank: '${standing.rank}',
      rankColor: standing.isPostseasonRank
          ? AppColors.textPrimary
          : AppColors.textMuted,
      team: Row(
        children: [
          if (!large) ...[
            TeamLogo(teamCode: standing.teamCode, size: 24),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              standing.teamVisibleName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: isMyTeam ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      wins: '${standing.wins}',
      losses: '${standing.losses}',
      draws: '${standing.draws}',
      winRate: standing.winRateText,
      gamesBehind: standing.gamesBehindText,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
    );
    final radius = BorderRadius.circular(14);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isMyTeam ? 6 : 0),
      child: Material(
        color: isMyTeam ? hero.soft : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            // MY팀 줄은 바깥 6만큼 들어간 만큼 안쪽을 줄여 칸 위치를 맞춘다.
            padding: EdgeInsets.symmetric(horizontal: isMyTeam ? 10 : 16),
            child: cells,
          ),
        ),
      ),
    );
  }
}

/// 한 줄의 칸 배치. 머리글 줄과 팀 줄이 같은 너비를 쓴다.
class _Cells extends StatelessWidget {
  const _Cells({
    required this.large,
    required this.height,
    required this.rank,
    required this.team,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.gamesBehind,
    required this.style,
    this.rankColor,
  });

  final bool large;
  final double height;
  final String rank;
  final Color? rankColor;
  final Widget team;
  final String wins;
  final String losses;
  final String draws;
  final String winRate;
  final String gamesBehind;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final header = rankColor == null;
    Widget right(String text, double width, {TextStyle? override}) => SizedBox(
      width: width,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(text, maxLines: 1, style: override ?? style),
      ),
    );
    final gap = SizedBox(width: _Cols.gap(large));
    final muted = header ? style : style.copyWith(color: AppColors.textMuted);
    return SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(
            width: _Cols.rank(large),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                rank,
                maxLines: 1,
                style: header
                    ? style
                    : style.copyWith(
                        color: rankColor,
                        fontWeight: FontWeight.w800,
                      ),
              ),
            ),
          ),
          gap,
          Expanded(child: team),
          gap,
          right(wins, _Cols.wins(large)),
          gap,
          right(losses, _Cols.wins(large)),
          if (!large) right(draws, _Cols.draws, override: muted),
          gap,
          right(
            winRate,
            _Cols.winRate(large),
            override: header
                ? style
                : style.copyWith(fontWeight: FontWeight.w700),
          ),
          gap,
          right(gamesBehind, _Cols.gamesBehind(large), override: muted),
          // 줄 끝 화살표 (A4 "줄 끝 화살표는 그대로", 사용자 결정 2026-12-19).
          SizedBox(
            width: _Cols.chevron(large),
            child: header
                ? null
                : Align(
                    alignment: Alignment.centerRight,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textFaint,
                      size: large ? 16 : 20,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PostseasonLine extends StatelessWidget {
  const _PostseasonLine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 24,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(child: Divider(height: 1)),
            SizedBox(width: 8),
            Text(
              StandingTable.postseasonLineLabel,
              style: TextStyle(color: AppColors.textFaint, fontSize: 11),
            ),
            SizedBox(width: 8),
            Expanded(child: Divider(height: 1)),
          ],
        ),
      ),
    );
  }
}
