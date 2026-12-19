import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/attendance/domain/entities/attendance_list.dart';
import 'package:jikgwan/features/attendance/domain/entities/attendance_record.dart';
import 'package:jikgwan/features/attendance/domain/entities/attendance_summary.dart';
import 'package:jikgwan/features/game/domain/entities/game_status.dart';

import '../attendance_test_helpers.dart';

AttendanceRecord _record(String id, AttendanceGame game) =>
    AttendanceRecord.create(
      id: id,
      game: game,
      source: AttendanceRecordSource.summary,
      now: DateTime.utc(2026, 11, 26),
    );

void main() {
  group('AttendanceSummary', () {
    // 두산(OB) 기준: 승 3:1(원정 3, 홈 1), 패 3:5, 무 4:4, 취소, 다른 팀 경기.
    final records = [
      _record('win', attendanceGame('g1', homeScore: 1, awayScore: 3)),
      _record('loss', attendanceGame('g2', stadium: '대전')),
      _record('draw', attendanceGame('g3', homeScore: 4, awayScore: 4)),
      _record(
        'cancel',
        attendanceGame(
          'g4',
          homeScore: null,
          awayScore: null,
          status: GameStatus.cancelled,
          stadium: '수원',
        ),
      ),
      _record(
        'other',
        attendanceGame('g5', home: 'HH', away: 'LT', stadium: ' 대전 '),
      ),
      _record('no-stadium', attendanceGame('g6', stadium: null)),
    ];

    test('counts wins over wins plus losses, excluding draws and cancels', () {
      final summary = AttendanceSummary.of(records, favoriteTeamCode: 'OB');

      expect(summary.countText, '6경기');
      expect(summary.wins, 1);
      // g2, g6 모두 두산 3:5 LG.
      expect(summary.losses, 2);
      expect(summary.winRateText, '.333');
      expect(summary.winRateCaption, '1승 2패');
      expect(summary.heroCaption, '직관 승률 · 1승 2패');
    });

    test('counts each stadium once in first-seen order', () {
      final summary = AttendanceSummary.of(records, favoriteTeamCode: 'OB');

      expect(summary.stadiums, ['잠실', '대전', '수원']);
      expect(summary.stadiumCountText, '3곳');
      expect(summary.heroStadiumLine, '구장 3곳 · 잠실, 대전, 수원');
    });

    test('shortens the hero stadium line after three', () {
      final summary = AttendanceSummary.of([
        for (final (i, stadium) in ['잠실', '대전', '수원', '사직', '문학'].indexed)
          _record('$i', attendanceGame('g$i', stadium: stadium)),
      ], favoriteTeamCode: null);

      expect(summary.heroStadiumLine, '구장 5곳 · 잠실, 대전, 수원 외 2');
    });

    test('shows a dash without a favorite team or its games', () {
      final none = AttendanceSummary.of(records, favoriteTeamCode: null);
      expect(none.winRateText, '-');
      expect(none.winRateCaption, 'MY팀을 고르면 보여요');
      expect(none.heroCaption, '직관 승률 · MY팀을 고르면 보여요');

      final otherTeam = AttendanceSummary.of(records, favoriteTeamCode: 'NC');
      expect(otherTeam.winRateText, '-');
      expect(otherTeam.winRateCaption, 'MY팀 경기 기록이 없어요');
    });

    test('home lines (KAN-179)', () {
      final summary = AttendanceSummary.of(records, favoriteTeamCode: 'OB');
      expect(summary.homeLine, '6경기 · 1승 2패 · 승률 .333');
      expect(
        summary.visitLine('마지막 11.26 (목) 잠실'),
        '다녀온 구장 3곳 · 마지막 11.26 (목) 잠실',
      );

      final none = AttendanceSummary.of(records, favoriteTeamCode: null);
      expect(none.homeLine, '6경기');
      final noStadium = AttendanceSummary.of([
        _record('a', attendanceGame('g1', stadium: null)),
      ], favoriteTeamCode: null);
      expect(noStadium.visitLine('마지막 11.26 (목)'), '마지막 11.26 (목)');
      expect(
        _record('a', attendanceGame('g1')).lastVisitText,
        '마지막 11.26 (목) 잠실',
      );
    });

    test('formats a perfect record as 1.000', () {
      final summary = AttendanceSummary.of([
        _record('a', attendanceGame('g1', homeScore: 1, awayScore: 3)),
      ], favoriteTeamCode: 'OB');

      expect(summary.winRateText, '1.000');
    });
  });

  group('AttendanceList seasons', () {
    final list = AttendanceList([
      _record('a', attendanceGame('g1')),
      _record('b', attendanceGame('g2', date: '2025-09-01')),
    ]);

    test(
      'seasonOf filters by season and is empty for a season without records',
      () {
        expect(list.seasonOf(2025).records.single.id, 'b');
        expect(list.seasonOf(2024).records, isEmpty);
      },
    );

    test('defaultSeasonYear is the latest season with records', () {
      expect(list.defaultSeasonYear(2027), 2026);
      expect(AttendanceList(const []).defaultSeasonYear(2027), 2027);
    });
  });

  test('no stadium line without stadiums, result codes for the badge', () {
    final summary = AttendanceSummary.of([
      _record('a', attendanceGame('g1', stadium: null)),
    ], favoriteTeamCode: null);
    expect(summary.heroStadiumLine, isNull);

    expect(AttendanceBadge.win.resultCode, 'W');
    expect(AttendanceBadge.loss.resultCode, 'L');
    expect(AttendanceBadge.draw.resultCode, 'D');
    expect(AttendanceBadge.cancelled.resultCode, isNull);
  });
}
